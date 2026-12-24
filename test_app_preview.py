"""Tests for the live preview runner. Needs R with shiny, and macOS.

    .venv/bin/python test_app_preview.py
"""
import os
import sys
import urllib.request
from concurrent.futures import ThreadPoolExecutor

import app_preview as ap

if ap.unavailable_reason("http://localhost:8501"):
    sys.exit("Skipped: " + ap.unavailable_reason("http://localhost:8501"))

HERE = os.path.dirname(os.path.abspath(__file__))
os.environ["GEMINI_API_KEY"] = "SECRET-FOR-TEST"
MARKER = os.path.expanduser("~/shiny-preview-test-should-not-exist")


def app(ui, before=""):
    return f"library(shiny)\n{before}\nshinyApp(fluidPage({ui}), function(input, output, session) {{}})\n"


PROBE = f'''
try_it <- function(e) tryCatch({{ force(e); "ALLOWED" }}, error = function(x) "blocked", warning = function(x) "blocked")
probe <- c(
  readfile = try_it(readLines("{HERE}/app_new.py", n = 1)),
  writehome = try_it(writeLines("x", "{MARKER}")),
  internet = try_it(readLines("https://example.com", n = 1)),
  direct = try_it(close(socketConnection("example.com", 80, open = "r+", timeout = 5))),
  key = if (nzchar(Sys.getenv("GEMINI_API_KEY"))) "ALLOWED" else "blocked",
  tempfile = try_it(writeLines("x", tempfile())))
'''
CASES = {
    "good": app('p("REAL ", format(qnorm(0.975), digits = 6))'),
    "probe": app('p(paste(names(probe), probe, sep = "=", collapse = ";"))', PROBE),
    "missing": "library(notARealPackage)\n" + app('p("x")'),
    "syntax": "library(shiny)\nshinyApp(fluidPage(, ",
}
failures = []


def check(label, ok, detail=""):
    print(f"  {'PASS' if ok else 'FAIL'}  {label}" + ("" if ok else f"\n        {detail}"))
    if not ok:
        failures.append(label)


def get(p):
    return urllib.request.urlopen(p.url, timeout=10).read().decode() if p.url else ""


check("refuses on a public address", ap.unavailable_reason("https://my-app.example.com") is not None)
check("refuses when the address is unknown", ap.unavailable_reason(None) is not None)

with ThreadPoolExecutor(2) as ex:
    P = dict(zip(CASES, ex.map(ap.start, CASES.values())))
try:
    check("a working app starts and shows R's own result", "REAL 1.95996" in " ".join(get(P["good"]).split()), get(P["good"])[-300:])
    page = get(P["probe"])
    for what in ("readfile", "writehome", "internet", "direct", "key"):
        check(f"sandbox blocks: {what}", f"{what}=blocked" in page, P["probe"].error or page[-600:])
    check("temporary files still work", "tempfile=ALLOWED" in page)
    check("nothing was written to the home folder", not os.path.exists(MARKER))
    check("a missing package is named", "notARealPackage is not installed" in (P["missing"].error or ""), P["missing"].error)
    check("broken code shows R's error", "Error" in (P["syntax"].error or ""), P["syntax"].error)
    old = P["good"]
    more = [ap.start(CASES["good"]) for _ in range(ap.MAX_RUNNING)]
    check("the oldest preview is stopped", not old.running and more[-1].running)
finally:
    ap.stop_all()
check("stopping removes the process and its files", all(not p.running and not os.path.exists(p.dir) for p in [*P.values(), *more]))

print()
if failures:
    print(f"{len(failures)} check(s) failed: {', '.join(failures)}")
    sys.exit(1)
print("All live preview checks passed.")
