"""Check and smoke-test the Supabase backend.

    python setup_supabase.py            # check connectivity, tables, functions
    python setup_supabase.py --test     # also run a full read/write round trip

The round trip writes to a throwaway account (`__smoke_test__`) and deletes it
afterwards, so it is safe to run against a live project.
"""

import sys

from dotenv import load_dotenv

load_dotenv()

import data_store as ds  # noqa: E402  (must come after load_dotenv)

SMOKE_USER = "__smoke_test__"


def check():
    print(f"Supabase URL : {ds._supabase_url() or '(not set)'}")
    key = ds._supabase_key()
    print(f"Supabase key : {(key[:18] + '...') if key else '(not set)'}")
    print()

    report = ds.health_check()
    if not report["configured"]:
        print("✗ Not configured. Set SUPABASE_URL and SUPABASE_KEY in .env")
        return False

    for table, status in report["tables"].items():
        print(f"  {'✓' if status == 'ok' else '✗'} table {table}: {status}")
    for fn, status in report["functions"].items():
        print(f"  {'✓' if status == 'ok' else '✗'} function {fn}(): {status}")
    print()

    if report["ok"]:
        print("✓ Backend is ready.")
    else:
        print("✗ Schema is incomplete. Open the Supabase SQL editor and run")
        print("  the contents of supabase_schema.sql, then re-run this script.")
    return report["ok"]


def cleanup():
    ds._request("DELETE", ds.PROJECTS_TABLE, params={"username": f"eq.{SMOKE_USER}"},
                prefer="return=minimal")
    ds._request("DELETE", ds.TOKEN_USAGE_TABLE, params={"username": f"eq.{SMOKE_USER}"},
                prefer="return=minimal")
    ds._request("DELETE", ds.PROFILES_TABLE, params={"username": f"eq.{SMOKE_USER}"},
                prefer="return=minimal")


def smoke_test():
    print("Running round trip against the live project...")
    print()
    cleanup()
    failures = []

    def check_step(label, got, want):
        ok = got == want
        print(f"  {'✓' if ok else '✗'} {label}: got {got!r}, want {want!r}")
        if not ok:
            failures.append(label)

    # Profiles / plan selection
    ds.set_plan(SMOKE_USER, ds.FREE_PLAN)
    check_step("plan stored as Free", ds.get_profile(SMOKE_USER)["plan"], "Free")

    ds.set_plan(SMOKE_USER, ds.PRO_PLAN)
    check_step("plan upgraded to Pro", ds.get_profile(SMOKE_USER)["plan"], "Pro")

    # Generation quota
    check_step("initial generation count", ds.get_generation_count(SMOKE_USER), 0)
    check_step("atomic increment returns 1", ds.increment_generation_count(SMOKE_USER), 1)
    check_step("atomic increment returns 2", ds.increment_generation_count(SMOKE_USER), 2)
    check_step("count persisted", ds.get_generation_count(SMOKE_USER), 2)

    # An upgrade must not reset the counter
    ds.set_plan(SMOKE_USER, ds.PRO_PLAN)
    check_step("set_plan preserves count", ds.get_generation_count(SMOKE_USER), 2)

    # Free-tier gating
    ds._request("PATCH", ds.PROFILES_TABLE, params={"username": f"eq.{SMOKE_USER}"},
                json_body={"generation_count": 0}, prefer="return=minimal")
    check_step("Free can generate at 0 runs", ds.can_generate(SMOKE_USER, ds.FREE_PLAN), True)
    ds.increment_generation_count(SMOKE_USER)
    check_step("Free blocked after 1 run", ds.can_generate(SMOKE_USER, ds.FREE_PLAN), False)
    check_step("Pro still allowed", ds.can_generate(SMOKE_USER, ds.PRO_PLAN), True)

    # Token usage
    check_step("tokens start at 0", ds.get_daily_tokens(SMOKE_USER), 0)
    ds.add_tokens(SMOKE_USER, 1200)
    ds.add_tokens(SMOKE_USER, 800)
    check_step("tokens accumulate", ds.get_daily_tokens(SMOKE_USER), 2000)

    # Saved projects
    projects = [
        {"id": "smoke-1", "name": "Alpha", "step": 3, "generated_code": "shinyApp(ui, server)"},
        {"id": "smoke-2", "name": "Beta", "step": 1, "generated_code": ""},
    ]
    ds.save_saved_chats(SMOKE_USER, projects)
    loaded = ds.load_saved_chats(SMOKE_USER)
    check_step("both projects saved", len(loaded), 2)
    check_step("project state round trips",
               [p.get("name") for p in loaded], ["Alpha", "Beta"])
    check_step("nested field survives jsonb",
               next((p["generated_code"] for p in loaded if p["id"] == "smoke-1"), None),
               "shinyApp(ui, server)")

    ds.save_saved_chats(SMOKE_USER, projects[:1])
    check_step("deleted project removed", len(ds.load_saved_chats(SMOKE_USER)), 1)

    cleanup()
    check_step("cleanup removed profile", ds.get_generation_count(SMOKE_USER), 0)
    check_step("cascade removed projects", ds.load_saved_chats(SMOKE_USER), [])

    print()
    if failures:
        print(f"✗ {len(failures)} check(s) failed: {', '.join(failures)}")
        if ds.get_last_error():
            print(f"  last backend error: {ds.get_last_error()}")
        return False
    print("✓ All backend round trips passed.")
    return True


if __name__ == "__main__":
    ok = check()
    if ok and "--test" in sys.argv:
        print()
        ok = smoke_test()
    sys.exit(0 if ok else 1)
