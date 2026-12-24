"""Tests for finding settings a package's example passes but its source ignores.

    .venv/bin/python test_dead_settings.py
"""
import os
import re
import shutil
import subprocess
import sys
import tempfile

_src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "app_new.py")).read()
_START, _END = "def _skip_balanced", "# Parse roxygen"
if _START not in _src or _END not in _src:
    sys.exit("Could not locate the parser section in app_new.py; update _START/_END.")
_ns = {"re": re, "os": os, "shutil": shutil, "subprocess": subprocess, "tempfile": tempfile,
       "__file__": os.path.join(os.path.dirname(os.path.abspath(__file__)), "app_new.py")}
exec(_src[_src.index(_START):_src.index(_END)], _ns)
ignored, overrides, dead = _ns["find_ignored_settings"], _ns["find_overrides"], _ns["find_control_problems"]
failures = []


def check(label, got, want):
    print(f"  {'PASS' if got == want else 'FAIL'}  {label}" + ("" if got == want else f"\n        got  {got}\n        want {want}"))
    if got != want:
        failures.append(label)


SOURCE = """design <- function(T, accr, tests, opts) {
  K = length(tests)            # accr$LTFU in a comment does not count
  if (is.null(accr$G.ltfu)) g = 0 else g = accr$G.ltfu
  A = accr$A; other.accr$beta
  if (is.null(alpha) && !is.null(overall.alpha)) alpha = f(overall.alpha)
  setting$accr = accr
  opts[["size"]]
}"""
EXAMPLE = """my.accr = list(
  A = 23, LTFU = 0,   # note, with a comma
  label = "a, b", G.ltfu = function(t){c(0, 1)}
)
design(T = c(1, 2), accr = my.accr, tests = list(IA = 1, FA = 2), opts = list(size = 1, color = "red"))"""
check("finds settings the source never reads", ignored("design", SOURCE, EXAMPLE),
      {"accr": {"read": ["A", "G.ltfu"], "ignored": ["LTFU", "label"]}, "opts": {"read": ["size"], "ignored": ["color"]}})
check("lists used by position are not flagged", "tests" in ignored("design", SOURCE, EXAMPLE), False)
check("nothing is claimed without source", ignored("design", "", EXAMPLE), {})
check("nothing is claimed without an example", ignored("design", SOURCE, ""), {})
check("finds arguments that override each other", overrides(SOURCE), [("alpha", "overall.alpha")])


def flagged(code, **known):
    return [p.split("`")[1] for p in dead(code, **known)]


check("flags an input wired to an ignored setting", flagged("x = list(LTFU = input$ltfu, A = input$a)", ignored=["LTFU"]), ["LTFU"])
check("flags one wired through a reactive", flagged("list(timing = timing_values())", ignored=["timing"]), ["timing"])
check("does not flag a similar name", flagged("list(G.LTFU = input$x, LTFU = 0)", ignored=["LTFU"]), [])

PAIR = [("alpha", "overall.alpha")]
check("flags both of an overriding pair", flagged("a <- f(x)\nlist(sf = s, alpha = a, overall.alpha = input$o)", overrides=PAIR), ["alpha"])
check("allows the unused one to be NULL", flagged("list(alpha = NULL, overall.alpha = input$o)", overrides=PAIR), [])
check("allows a variable that can be NULL", flagged("a <- if (own) f(x) else NULL\nlist(alpha = a, overall.alpha = input$o)", overrides=PAIR), [])
check("allows separate calls", flagged("if (own) list(alpha = a) else list(overall.alpha = input$o)", overrides=PAIR), [])

fix = _ns["fix_repeated_vectors"]
check("unwraps rep() around a full-length result", fix("g <- function(t) { \n  rep(1 - (1 - p)^(t / 12), length(t)) \n}"), "g <- function(t) { \n  (1 - (1 - p)^(t / 12)) \n}")
for same in ["function(s) rep(1, length(s))", "function(s) rep(max(s), length(s))", "function(s) rep(s, 2)", "function(s) 1 - s"]:
    check(f"leaves {same} alone", fix(same), same)
check("flags an option whose values stay NULL", flagged("list(status = input$x, HRx = NULL, Tx = NULL)"), ["status"])
check("allows a fixed status", flagged('list(status = "N", HRx = NULL, Tx = NULL)'), [])
check("flags calls to internal functions", flagged("nph <- f.extract(d)", internal=["f.extract"]), ["f.extract()"])
check("flags pkg::internal() too", flagged("nph <- pkg::f.extract(d)", internal=["f.extract"]), ["f.extract()"])
check("allows pkg:::internal()", flagged("nph <- pkg:::f.extract(d)", internal=["f.extract"]), [])
check("allows the app's own function of that name", flagged("h0 <- function(t) exp(-t)\nh0(3)", internal=["h0"]), [])
check("notes a supported setting that is switched off", flagged("list(A = 1, G.ltfu = function(t) { rep(0, length(t)) })", supported=["G.ltfu"]), ["G.ltfu"])
check("notes a supported setting that is missing", flagged("list(A = 1)", supported=["G.ltfu"]), ["G.ltfu"])
check("accepts one that is used", flagged("list(G.ltfu = function(t) 1 - (1 - p)^(t / 12))", supported=["G.ltfu"]), [])

CODES = {
    "outer": "outer = function(x, side = 1) { inner(x, side) }",
    "inner": "inner <- function(x, side) {\n if (side == 1) { U1 = x; sum(U1) } else { UU2 = x; sum(U2) }\n}",
    "other": 'other <- function(d, kind) { if (kind == "a") subset(d, height > 1) else d$z }',
}
broken = _ns["find_broken_options"]
if shutil.which("Rscript"):
    pkg = [{"type": "package", "functions": ["fit(x)"], "function_codes": {"fit": "", "summary": "", "f.extract": ""}}]
    check("normal R functions are never internal", _ns["find_internal_functions"](pkg, _ns["standard_r_functions"]()), ["f.extract"])
    want = [{"fn": "inner", "variable": "U2", "arg": "side", "condition": "side == 1", "holds": False}]
    check("finds a broken option through a call", broken(["outer"], CODES), want)
    check("ignores data column names", broken(["other"], CODES), [])
    check("flags an input for a broken option", flagged("f(side = as.integer(input$side))", broken=want), ["side"])
    check("allows a fixed value for it", flagged("f(side = 1)", broken=want), [])
else:
    print("  SKIP  broken-option checks (Rscript not found)")

print()
if failures:
    sys.exit(f"{len(failures)} check(s) failed: {', '.join(failures)}")
print("All dead-setting checks passed.")
