"""Headless end-to-end check of the auth flow and Free/Pro gating.

    .venv/bin/python test_app_flow.py

Runs the real app under Streamlit's AppTest harness in a throwaway working
directory, so it never touches your local profiles.json / saved_chats.json.
"""
import os
import sys
import tempfile

PROJECT = os.path.dirname(os.path.abspath(__file__))
workdir = tempfile.mkdtemp()
os.chdir(workdir)
sys.path.insert(0, PROJECT)

# Force the local JSON fallback so this suite never writes to the live Supabase
# project. Setting the vars empty (rather than deleting them) also stops
# load_dotenv() inside the app from filling them back in from .env.
# Use setup_supabase.py --test to exercise the real backend.
os.environ["SUPABASE_URL"] = ""
os.environ["SUPABASE_KEY"] = ""

from streamlit.testing.v1 import AppTest  # noqa: E402
import data_store  # noqa: E402

APP = os.path.join(PROJECT, "app_new.py")


def _text(block):
    parts = []
    for kind in ("markdown", "caption", "info", "warning", "error", "success"):
        for el in getattr(block, kind, []):
            if isinstance(getattr(el, "value", None), str):
                parts.append(el.value)
    return " | ".join(parts)


def sidebar_text(at):
    return _text(at.sidebar)


def body_text(at):
    return _text(at)


def login(plan, username="free_user", password="free123"):
    """Walk the real login -> MFA -> plan-selection flow."""
    at = AppTest.from_file(APP, default_timeout=60)
    at.run()
    at.text_input(key="username_input_val_login").set_value(username)
    at.text_input(key="password_input_val_login").set_value(password)
    at.button[0].click().run()
    assert at.session_state.auth_step == "mfa", at.session_state.auth_step

    at.text_input(key="mfa_code_input_val").set_value(at.session_state.mfa_code)
    at.button[0].click().run()
    assert at.session_state.auth_step == "plan", at.session_state.auth_step

    at.radio(key="plan_choice_input_val").set_value(plan)
    at.run()
    at.button[0].click().run()  # "Enter Generator"
    assert at.session_state.authenticated, "did not authenticate"
    assert at.session_state.user_plan == plan, at.session_state.user_plan
    return at


def signed_in(plan, step=1, username="free_user"):
    """Fresh app already past auth, parked on a given step."""
    at = AppTest.from_file(APP, default_timeout=60)
    at.session_state.authenticated = True
    at.session_state.auth_step = "done"
    at.session_state.username = username
    at.session_state.user_plan = plan
    at.session_state.step = step
    at.session_state.current_project_id = "11111111"
    at.session_state.current_project_name = "Test Project"
    at.run()
    return at


print("=== 1. Login flow ends on the plan chooser, Free selected ===")
at = login("Free")
print("   plan:", at.session_state.user_plan, "| profile:", data_store.get_profile("free_user"))
assert "Generations left: **1 of 1**" in sidebar_text(at)
assert "Project history is a **Pro** feature" in sidebar_text(at)
print("   sidebar shows 1 generation left, history locked  ✅")

print()
print("=== 2. Free: generate allowed once ===")
at = signed_in("Free", step=3)
gen = [b for b in at.button if "Generate R Shiny Code" in b.label]
assert gen, "no generate button"
assert not gen[0].disabled, "generate should be enabled on the first run"
assert "1 of 1" in body_text(at)
print("   generate enabled, quota banner shown  ✅")

print()
print("=== 3. Free: no project history written ===")
assert data_store.load_saved_chats("free_user") == [], "Free plan wrote project history!"
print("   nothing persisted for Free  ✅")

print()
print("=== 4. Free: locked out after one generation ===")
data_store.increment_generation_count("free_user")
at = signed_in("Free", step=3)
gen = [b for b in at.button if "Generate R Shiny Code" in b.label]
assert gen[0].disabled, "generate should be disabled after the free run"
assert "Free generation already used" in body_text(at)
assert "Generations left: **0 of 1**" in sidebar_text(at)
print("   generate disabled + paywall shown  ✅")

print()
print("=== 5. Upgrade to Pro re-enables everything ===")
up = [b for b in at.sidebar.button if "Upgrade to Pro" in b.label]
assert up, "no upgrade button in sidebar"
up[0].click().run()
assert at.session_state.user_plan == "Pro", at.session_state.user_plan
gen = [b for b in at.button if "Generate R Shiny Code" in b.label]
assert not gen[0].disabled, "Pro generate should be enabled"
assert "Unlimited generations" in sidebar_text(at)
chats = data_store.load_saved_chats("free_user")
assert chats, "Pro plan should save project history"
print("   unlimited generations, history saved:", [c.get("name") for c in chats], " ✅")

print()
print("=== 6. Pro: repeat generations stay available ===")
data_store.increment_generation_count("free_user")
data_store.increment_generation_count("free_user")
at = signed_in("Pro", step=3)
gen = [b for b in at.button if "Generate R Shiny Code" in b.label]
assert not gen[0].disabled, "Pro should never be locked out"
assert "Free plan" not in body_text(at)
print("   3 runs used, still enabled  ✅")

print()
print("=== 7. Sidebar no longer prompts for API key or GitHub token ===")
labels = [w.label for w in at.sidebar.text_input]
print("   sidebar text inputs:", labels)
assert not any("API Key" in (l or "") for l in labels), "API key prompt still present"
assert not any("token" in (l or "").lower() for l in labels), "GitHub token prompt still in sidebar"
print("   neither prompt present  ✅")

print()
print("=== 8. GitHub token prompt only when reading from GitHub ===")
at = signed_in("Pro", step=1)
labels = [w.label for w in at.text_input]
assert not any("token" in (l or "").lower() for l in labels), f"token prompt with no URL: {labels}"
print("   no GitHub URL -> no token prompt  ✅")

at.text_area(key="github_urls_input_val").set_value("https://github.com/r-lib/clipr")
at.run()
labels = [w.label for w in at.text_input]
assert any("token" in (l or "").lower() for l in labels), f"token prompt missing: {labels}"
print("   GitHub URL entered -> token prompt appears:",
      [l for l in labels if "token" in (l or "").lower()], " ✅")

print()
print("=== 9. Pro login resumes saved history ===")
at = login("Pro")
print("   resumed project:", at.session_state["current_project_name"])
assert "Unlimited generations" in sidebar_text(at)
print("   pro login  ✅")

print()
print("=== 10. Storage backend status is surfaced in the sidebar ===")
at = signed_in("Pro", step=1)
side = sidebar_text(at)
if data_store.supabase_enabled():
    if data_store.get_last_error():
        assert "Supabase unreachable" in side, side[-400:]
        print("   configured but failing -> warning shown, app still works  ✅")
    else:
        assert "Connected to Supabase" in side, side[-400:]
        print("   connected to Supabase  ✅")
else:
    assert "Local storage" in side, side[-400:]
    print("   unconfigured -> local JSON fallback  ✅")

print()
print("ALL CHECKS PASSED")
print("workdir:", workdir, "->", sorted(os.listdir(workdir)))
