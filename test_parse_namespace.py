"""Regression tests for NAMESPACE export parsing in app_new.py.

    .venv/bin/python test_parse_namespace.py

Covers the formats that previously made whole packages show no functions:
export() lists spanning lines, quoted names, comments and exportPattern().
"""
import io
import os
import re
import sys
import tarfile
import zipfile

APP = os.path.join(os.path.dirname(os.path.abspath(__file__)), "app_new.py")

# app_new.py runs Streamlit at import time, so pull out just the parsers.
_src = open(APP).read()
_START, _END = "def _extract_braced_block", "# Parse an R script for function declarations"
if _START not in _src or _END not in _src:
    sys.exit(f"Could not locate the parser section in {APP}; update _START/_END.")
_ns = {"re": re, "io": io, "zipfile": zipfile, "tarfile": tarfile}
exec(_src[_src.index(_START):_src.index(_END)], _ns)
parse = _ns["parse_namespace_exports"]

failures = []


def check(label, got, want):
    ok = got == want
    print(f"  {'PASS' if ok else 'FAIL'}  {label}" + ("" if ok else f"\n        got  {got}\n        want {want}"))
    if not ok:
        failures.append(label)


check("one export per line", parse("export(b)\nexport(a)\n"), ["a", "b"])
check("list spanning lines", parse("export(a.b, c,\n       d_e,\n  f)\n"), ["a.b", "c", "d_e", "f"])
check("quoted names and inner comments", parse("export(\n  ## tools\n  \"coeftest\",\n  'lrtest'\n)"), ["coeftest", "lrtest"])
check("commented-out export is ignored", parse("export(a)\n# export(print.a, plot.a)\n"), ["a"])
check("other directives are ignored",
      parse('S3method(print, a)\nimportFrom(stats, lm)\nexportClasses(K)\nexportMethods(show)\nexport(a)'), ["a"])
check("backticked operator", parse("export(`%>%`, a)"), ["%>%", "a"])
check("exportPattern with a POSIX class", parse('exportPattern("^[[:alpha:]]+")', ["f1", ".hidden", "g"]), ["f1", "g"])
check("exportPattern with escaped dot", parse(r'exportPattern("\\.exact$")', ["wilcox.exact", "inexact", "irank"]), ["wilcox.exact"])
check("export and exportPattern combine", parse('export(irank)\nexportPattern("^w")', ["wtest", "zed"]), ["irank", "wtest"])
check("invalid pattern does not break the rest", parse('exportPattern("[")\nexport(a)', ["x"]), ["a"])
check("empty NAMESPACE", parse(""), [])

# Whole packages, through both upload formats, with source in a .q file.
FILES = {
    "demo/DESCRIPTION": "Package: demo\nDescription: A demo.\n",
    "demo/NAMESPACE": 'export(one,\n  two)\nexportPattern("^p_")\n',
    "demo/R/a.R": "one <- function(x, n = 2) { x + n }\np_three <- function(z) { z }\n",
    "demo/R/b.q": "two <- function(y) { y * 2 }\n",
}
zbuf, tbuf = io.BytesIO(), io.BytesIO()
with zipfile.ZipFile(zbuf, "w") as z:
    for name, text in FILES.items():
        z.writestr(name, text)
with tarfile.open(fileobj=tbuf, mode="w:gz") as t:
    for name, text in FILES.items():
        member = tarfile.TarInfo(name)
        member.size = len(text)
        t.addfile(member, io.BytesIO(text.encode()))
for kind, info in (("zip", _ns["parse_zip_package"](zbuf.getvalue())), ("tar.gz", _ns["parse_tar_package"](tbuf.getvalue()))):
    check(f"{kind}: no error", info.get("error"), None)
    check(f"{kind}: all exports listed", info["functions"], ["one", "p_three", "two"])
    check(f"{kind}: .q source is read", info["function_codes"].get("two"), "two <- function(y) { y * 2 }")

check("comment between arguments and body keeps the source",
      _ns["extract_function_bodies"]("f <- function(x)\n#\n# Notes\n#\n{\n  x\n}\n").get("f", "").endswith("{\n  x\n}"), True)
check("braceless one-liner still does not take the next body",
      "g" in _ns["extract_function_bodies"]("g <- function(x) x + 1\nh <- function(y) { y }\n"), False)

print()
if failures:
    print(f"{len(failures)} check(s) failed: {', '.join(failures)}")
    sys.exit(1)
print("All NAMESPACE parsing checks passed.")
