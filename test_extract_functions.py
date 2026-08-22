"""Regression tests for R source extraction in app_new.py.

    .venv/bin/python test_extract_functions.py

Covers the cases that previously truncated or mis-attributed function bodies:
a function-valued default argument (h0 = function(t){...}) ended the body at
the default's closing brace, and a braceless one-liner was handed the next
function's body.
"""
import os
import re
import sys

PROJECT = os.path.dirname(os.path.abspath(__file__))
APP = os.path.join(PROJECT, "app_new.py")

# app_new.py runs Streamlit at import time, so pull just the parsing helpers
# out of the source rather than importing the module.
_src = open(APP).read()
_START, _END = "def _skip_balanced", "# Parse roxygen"
if _START not in _src or _END not in _src:
    sys.exit(f"Could not locate the parser section in {APP}; update _START/_END.")
_ns = {"re": re}
exec(_src[_src.index(_START):_src.index(_END)], _ns)
extract_function_bodies = _ns["extract_function_bodies"]
extract_function_signatures = _ns["extract_function_signatures"]

R_SOURCE = r'''
# 1. The original failure: function-valued default arguments.
plot_AHR = function(Tmax = 50, r = 1, n = 450,
                   h0 = function(t){log(2)/12},
                   S0 = function(t){exp(-log(2)/12 * t)},
                   f.ws = NULL, method = "geometric.schoenfeld", ...){
  ahr = compute(h0, S0)
  plot(ahr, main = "AHR")
  return(ahr)
}

# 2. Plain function, no tricks.
plot_S = function(S = list(S0, S1), Tmax = 50){
  t = seq(0, Tmax, by = 0.1)
  plot(t, S[[1]](t))
}

# 3. Braces and parens inside string literals.
tricky_strings = function(x, label = "close } paren ) here", other = 'a { b ( c'){
  msg = "another } brace"
  return(paste(label, msg))
}

# 4. Braces inside comments.
tricky_comments = function(x){
  # this comment has a } and a ) in it
  y = x + 1  # trailing } comment
  return(y)
}

# 5. Braceless one-liner - has no extractable body.
one_liner = function(x) x + 1

# 6. Nested function defined inside the body.
outer_fn = function(a, b = 2){
  inner = function(z){ z * 2 }
  inner(a) + b
}

# 7. Assignment with <- rather than =.
arrow_fn <- function(q = function(s){ s }){
  q(1)
}
'''

bodies = extract_function_bodies(R_SOURCE)
failures = []


def check(label, cond, detail=""):
    print(f"  {'PASS' if cond else 'FAIL'}  {label}" + (f"  [{detail}]" if detail and not cond else ""))
    if not cond:
        failures.append(label)


def _strip_literals(s):
    """Drop string literals and comments so brace counting means something."""
    out, i, n = [], 0, len(s)
    while i < n:
        c = s[i]
        if c in "\"'":
            quote, i = c, i + 1
            while i < n:
                if s[i] == "\\":
                    i += 2
                    continue
                if s[i] == quote:
                    i += 1
                    break
                i += 1
            continue
        if c == "#":
            while i < n and s[i] != "\n":
                i += 1
            continue
        out.append(c)
        i += 1
    return "".join(out)


def complete(name):
    """Complete when the code braces balance and the body ends on the closer."""
    b = bodies.get(name, "")
    if not b or not b.rstrip().endswith("}"):
        return False
    code = _strip_literals(b)
    return code.count("{") == code.count("}")


print("extracted:", sorted(bodies))
print()

check("plot_AHR is complete (regression: truncated at the h0 default)", complete("plot_AHR"))
check("plot_AHR keeps its real body", "return(ahr)" in bodies.get("plot_AHR", ""))
check("plot_AHR keeps the function-valued defaults",
      "S0 = function(t){exp(-log(2)/12 * t)}" in bodies.get("plot_AHR", ""))

check("plot_S is complete", complete("plot_S"))

check("string literals do not break brace counting", complete("tricky_strings"))
check("tricky_strings keeps its closing statement", "paste(label, msg)" in bodies.get("tricky_strings", ""))

check("comments do not break brace counting", complete("tricky_comments"))
check("tricky_comments keeps its closing statement", "return(y)" in bodies.get("tricky_comments", ""))

check("braceless one-liner is skipped, not given another function's body",
      "one_liner" not in bodies)

check("outer_fn is complete", complete("outer_fn"))
check("nested inner function is kept inside outer_fn",
      "inner = function(z){ z * 2 }" in bodies.get("outer_fn", ""))
check("nested inner is also extracted on its own", complete("inner"))

check("arrow_fn (<- assignment) is complete", complete("arrow_fn"))

# No extracted body may contain a later top-level definition.
for name, body in bodies.items():
    swallowed = [o for o in bodies
                 if o != name and (f"\n{o} = function" in body or f"\n{o} <- function" in body)]
    nested_ok = name == "outer_fn" and swallowed == ["inner"]
    check(f"{name} does not swallow another definition", not swallowed or nested_ok, str(swallowed))

print()
print("--- signatures (formals) ---")
sigs = extract_function_signatures(R_SOURCE)
print("extracted:", sorted(sigs))
print()

# A function-valued default must be captured whole, not truncated at its paren.
check("plot_AHR formals are complete",
      sigs.get("plot_AHR", "").endswith("..."), repr(sigs.get("plot_AHR"))[:90])
check("plot_AHR keeps a function-valued default intact",
      "h0 = function(t){log(2)/12}" in sigs.get("plot_AHR", ""))

# Anonymous functions in defaults are not top-level definitions.
check("anonymous default is not recorded as its own function", "h0" not in sigs)
check("nested inner function is not top-level", "inner" not in sigs)
check("argument-position function is not top-level", "q" not in sigs)

# A `)` inside a string default must not end the signature early.
check("string literal containing ) does not truncate formals",
      "other = 'a { b ( c'" in sigs.get("tricky_strings", ""),
      repr(sigs.get("tricky_strings"))[:90])

check("braceless one-liner still yields formals", sigs.get("one_liner") == "x")
check("arrow_fn formals captured", "q = function(s){ s }" in sigs.get("arrow_fn", ""))
check("outer_fn formals captured", sigs.get("outer_fn") == "a, b = 2")

print()
if failures:
    print(f"{len(failures)} check(s) failed: {', '.join(failures)}")
    sys.exit(1)
print(f"All {len(bodies) + 21} extraction checks passed.")
