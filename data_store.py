"""Persistence layer for the R Shiny Code Generator.

Every read/write the app performs goes through this module. When Supabase
credentials are present in the environment it talks to Supabase over the REST
(PostgREST) API; otherwise it transparently falls back to the local JSON files
that the app has always used, so the app runs unchanged before the Supabase
project exists.

To switch the app over to Supabase, set these in `.env` and restart:

    SUPABASE_URL=https://<project-ref>.supabase.co
    SUPABASE_KEY=<service_role or anon key>

The tables it expects are defined in `supabase_schema.sql`.
"""

import json
import os
from datetime import datetime

import requests

# --- Plans -----------------------------------------------------------------

FREE_PLAN = "Free"
PRO_PLAN = "Pro"

# A Free account may run the generator this many times, total.
FREE_GENERATION_LIMIT = 1

# Daily token allowances per plan. One generation costs ~20k tokens (the
# knowledge base dominates the prompt), so the Free allowance has to clear a
# single run or its one permitted generation always ends over the meter.
PLAN_TOKEN_LIMITS = {FREE_PLAN: 30000, PRO_PLAN: 500000}

# --- Local fallback files ---------------------------------------------------

TOKEN_USAGE_FILE = "token_usage.json"
SAVED_CHATS_FILE = "saved_chats.json"
PROFILES_FILE = "profiles.json"

# --- Supabase configuration -------------------------------------------------

def _supabase_url():
    # Read at call time so it works no matter when load_dotenv() runs.
    return os.getenv("SUPABASE_URL", "").rstrip("/")


def _supabase_key():
    return os.getenv("SUPABASE_KEY", "") or os.getenv("SUPABASE_SERVICE_KEY", "")


PROFILES_TABLE = "profiles"
PROJECTS_TABLE = "projects"
TOKEN_USAGE_TABLE = "token_usage"

_last_error = None


def supabase_enabled():
    """True when both Supabase credentials are configured."""
    return bool(_supabase_url() and _supabase_key())


def get_last_error():
    """The most recent Supabase failure, if any (the app surfaces this)."""
    return _last_error


def _headers(extra=None):
    key = _supabase_key()
    headers = {
        "apikey": key,
        "Authorization": f"Bearer {key}",
        "Content-Type": "application/json",
    }
    if extra:
        headers.update(extra)
    return headers


def _request(method, path, params=None, json_body=None, prefer=None):
    url = f"{_supabase_url()}/rest/v1/{path}"
    extra = {"Prefer": prefer} if prefer else None
    res = requests.request(
        method,
        url,
        headers=_headers(extra),
        params=params,
        json=json_body,
        timeout=10,
    )
    if not res.ok:
        # PostgREST returns a JSON body explaining the failure; keep it, it is
        # far more useful than the bare status code.
        raise RuntimeError(f"{res.status_code} {res.text.strip()[:300]}")
    if res.text.strip():
        return res.json()
    return []


def _rpc(function_name, payload):
    return _request("POST", f"rpc/{function_name}", json_body=payload)


def _record_error(exc):
    global _last_error
    _last_error = str(exc)


def _clear_error():
    global _last_error
    _last_error = None


def _ensure_profile(username):
    """Create the profile row if missing, without touching an existing one.

    profiles is the FK parent of projects and token_usage, so it has to exist
    before either is written. `ignore-duplicates` makes this a no-op when the
    row is already there — a merge upsert would reset the user's plan.
    """
    _request(
        "POST",
        PROFILES_TABLE,
        json_body={"username": username},
        prefer="resolution=ignore-duplicates,return=minimal",
    )


# ---------------------------------------------------------------------------
# Local JSON helpers (fallback store)
# ---------------------------------------------------------------------------

def _read_json(path):
    if os.path.exists(path):
        try:
            with open(path, "r") as f:
                return json.load(f)
        except Exception:
            pass
    return {}


def _write_json(path, payload):
    try:
        with open(path, "w") as f:
            json.dump(payload, f)
    except Exception:
        pass


# ---------------------------------------------------------------------------
# Profiles: plan selection and generation counts
# ---------------------------------------------------------------------------

def _default_profile(username):
    return {"username": username, "plan": FREE_PLAN, "generation_count": 0}


def get_profile(username):
    """Return the stored profile for `username`, creating a default if absent."""
    if not username:
        return _default_profile("")

    if supabase_enabled():
        try:
            rows = _request(
                "GET",
                PROFILES_TABLE,
                params={"username": f"eq.{username}", "select": "*", "limit": 1},
            )
            _clear_error()
            if rows:
                row = rows[0]
                return {
                    "username": username,
                    "plan": row.get("plan") or FREE_PLAN,
                    "generation_count": row.get("generation_count") or 0,
                }
            return _default_profile(username)
        except Exception as exc:
            _record_error(exc)

    profiles = _read_json(PROFILES_FILE)
    stored = profiles.get(username)
    if not stored:
        return _default_profile(username)
    return {
        "username": username,
        "plan": stored.get("plan", FREE_PLAN),
        "generation_count": stored.get("generation_count", 0),
    }


def save_profile(profile):
    """Persist a full profile record."""
    username = profile.get("username")
    if not username:
        return

    if supabase_enabled():
        try:
            _request(
                "POST",
                PROFILES_TABLE,
                json_body={
                    "username": username,
                    "plan": profile.get("plan", FREE_PLAN),
                    "generation_count": profile.get("generation_count", 0),
                    "updated_at": datetime.utcnow().isoformat(),
                },
                prefer="resolution=merge-duplicates,return=minimal",
            )
            _clear_error()
            return
        except Exception as exc:
            _record_error(exc)

    profiles = _read_json(PROFILES_FILE)
    profiles[username] = {
        "plan": profile.get("plan", FREE_PLAN),
        "generation_count": profile.get("generation_count", 0),
    }
    _write_json(PROFILES_FILE, profiles)


def set_plan(username, plan):
    """Record the plan the user selected. Returns the updated profile."""
    profile = get_profile(username)
    profile["plan"] = PRO_PLAN if plan == PRO_PLAN else FREE_PLAN
    save_profile(profile)
    return profile


def get_generation_count(username):
    return get_profile(username).get("generation_count", 0)


def increment_generation_count(username):
    """Count one completed generation run. Returns the new total.

    Uses a server-side atomic increment so two concurrent sessions cannot both
    read the same count and overwrite each other past the free-tier limit.
    """
    if not username:
        return 0

    if supabase_enabled():
        try:
            new_count = _rpc("increment_generation", {"p_username": username})
            _clear_error()
            if isinstance(new_count, int):
                return new_count
            return get_generation_count(username)
        except Exception as exc:
            _record_error(exc)

    profile = get_profile(username)
    profile["generation_count"] = profile.get("generation_count", 0) + 1
    save_profile(profile)
    return profile["generation_count"]


def health_check():
    """Report whether the Supabase backend is usable.

    Returns {"configured", "ok", "tables": {name: status}, "functions": {...},
    "error"} without raising, so callers can render it.
    """
    report = {"configured": supabase_enabled(), "ok": False, "tables": {}, "functions": {}, "error": None}
    if not supabase_enabled():
        report["error"] = "SUPABASE_URL / SUPABASE_KEY not set"
        return report

    all_ok = True
    for table in (PROFILES_TABLE, PROJECTS_TABLE, TOKEN_USAGE_TABLE):
        try:
            _request("GET", table, params={"select": "*", "limit": 1})
            report["tables"][table] = "ok"
        except Exception as exc:
            report["tables"][table] = str(exc)
            all_ok = False

    # Probe with the real argument names but a null username: if the function
    # exists the insert trips the NOT NULL constraint and rolls back (nothing
    # is written); if it does not exist PostgREST answers PGRST202.
    probes = {
        "increment_generation": {"p_username": None},
        "add_token_usage": {"p_username": None, "p_tokens": 0},
    }
    for fn, args in probes.items():
        try:
            _rpc(fn, args)
            report["functions"][fn] = "ok"
        except Exception as exc:
            if "PGRST202" in str(exc):
                report["functions"][fn] = "missing"
                all_ok = False
            else:
                report["functions"][fn] = "ok"

    report["ok"] = all_ok
    if all_ok:
        _clear_error()
    else:
        report["error"] = "one or more objects missing — run supabase_schema.sql"
    return report


def generations_remaining(username, plan):
    """Runs left for this account. None means unlimited (Pro)."""
    if plan == PRO_PLAN:
        return None
    return max(0, FREE_GENERATION_LIMIT - get_generation_count(username))


def can_generate(username, plan):
    remaining = generations_remaining(username, plan)
    return remaining is None or remaining > 0


# ---------------------------------------------------------------------------
# Token usage
# ---------------------------------------------------------------------------

def get_token_limit(plan):
    return PLAN_TOKEN_LIMITS.get(plan, PLAN_TOKEN_LIMITS[FREE_PLAN])


def get_daily_tokens(username):
    if not username:
        return 0
    today = datetime.now().strftime("%Y-%m-%d")

    if supabase_enabled():
        try:
            rows = _request(
                "GET",
                TOKEN_USAGE_TABLE,
                params={
                    "username": f"eq.{username}",
                    "usage_date": f"eq.{today}",
                    "select": "tokens",
                    "limit": 1,
                },
            )
            _clear_error()
            return rows[0].get("tokens", 0) if rows else 0
        except Exception as exc:
            _record_error(exc)

    usage = _read_json(TOKEN_USAGE_FILE)
    return usage.get(username, {}).get(today, 0)


def add_tokens(username, count):
    """Add `count` tokens to today's usage. Returns the new daily total."""
    if not username:
        return 0
    today = datetime.now().strftime("%Y-%m-%d")

    if supabase_enabled():
        try:
            _ensure_profile(username)
            new_total = _rpc(
                "add_token_usage", {"p_username": username, "p_tokens": int(count)}
            )
            _clear_error()
            if isinstance(new_total, int):
                return new_total
            return get_daily_tokens(username)
        except Exception as exc:
            _record_error(exc)

    usage = _read_json(TOKEN_USAGE_FILE)
    new_total = usage.get(username, {}).get(today, 0) + count
    usage.setdefault(username, {})[today] = new_total
    _write_json(TOKEN_USAGE_FILE, usage)
    return new_total


# ---------------------------------------------------------------------------
# Saved projects (chat history) — a Pro-only feature, gated by the caller
# ---------------------------------------------------------------------------

def load_saved_chats(username):
    if not username:
        return []

    if supabase_enabled():
        try:
            rows = _request(
                "GET",
                PROJECTS_TABLE,
                params={
                    "username": f"eq.{username}",
                    "select": "state",
                    "order": "updated_at.asc",
                },
            )
            _clear_error()
            return [row["state"] for row in rows if row.get("state")]
        except Exception as exc:
            _record_error(exc)

    return _read_json(SAVED_CHATS_FILE).get(username, [])


def save_saved_chats(username, chats):
    if not username:
        return

    if supabase_enabled():
        try:
            _ensure_profile(username)
            existing = _request(
                "GET",
                PROJECTS_TABLE,
                params={"username": f"eq.{username}", "select": "id"},
            )
            keep_ids = {str(c.get("id")) for c in chats if c.get("id")}
            for row in existing:
                if str(row.get("id")) not in keep_ids:
                    _request(
                        "DELETE",
                        PROJECTS_TABLE,
                        params={"id": f"eq.{row.get('id')}"},
                        prefer="return=minimal",
                    )
            now = datetime.utcnow().isoformat()
            payload = [
                {
                    "id": str(chat.get("id")),
                    "username": username,
                    "name": chat.get("name", "Untitled Project"),
                    "state": chat,
                    "updated_at": now,
                }
                for chat in chats
                if chat.get("id")
            ]
            if payload:
                _request(
                    "POST",
                    PROJECTS_TABLE,
                    json_body=payload,
                    prefer="resolution=merge-duplicates,return=minimal",
                )
            _clear_error()
            return
        except Exception as exc:
            _record_error(exc)

    all_chats = _read_json(SAVED_CHATS_FILE)
    all_chats[username] = chats
    _write_json(SAVED_CHATS_FILE, all_chats)
