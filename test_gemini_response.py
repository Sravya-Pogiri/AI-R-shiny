"""Regression tests for reading Gemini answers in app_new.py. No network.

    .venv/bin/python test_gemini_response.py

Gemini can split one answer into several parts; the app used to keep only the
first, which cut generated apps off after a few lines.
"""
import json
import os
import sys

APP = os.path.join(os.path.dirname(os.path.abspath(__file__)), "app_new.py")
_src = open(APP).read()
_START, _END = "def join_gemini_parts", "# Run the generated app for real"
if _START not in _src or _END not in _src:
    sys.exit(f"Could not locate the LLM section in {APP}; update _START/_END.")


class FakeRequests:
    reply = None

    @classmethod
    def post(cls, url, **kwargs):
        cls.url, cls.headers = url, kwargs["headers"]
        return cls

    @staticmethod
    def raise_for_status():
        pass

    @classmethod
    def json(cls):
        return cls.reply


_ns = {"requests": FakeRequests, "json": json}
exec(_src[_src.index(_START):_src.index(_END)], _ns)
failures = []


def ask(reply):
    FakeRequests.reply = reply
    return _ns["call_llm"]("Gemini", "m", "s", "p", "SECRET")


def answer(*parts):
    return {"candidates": [{"content": {"parts": list(parts)}}]}


def check(label, ok):
    print(f"  {'PASS' if ok else 'FAIL'}  {label}")
    if not ok:
        failures.append(label)


check("single part", ask(answer({"text": "library(shiny)"})) == "library(shiny)")
check("several parts are joined in order", ask(answer({"text": "value = 1"}, {"text": "0)\n"}, {"text": "x"})) == "value = 10)\nx")
check("thought summaries are left out", ask(answer({"text": "hmm", "thought": True}, {"text": "code"})) == "code")
check("a part without text is skipped", ask(answer({"text": "a"}, {"thoughtSignature": "z"})) == "a")
check("no candidates gives a readable error", ask({"candidates": []}).startswith("API Error"))
check("blocked answer gives a readable error", ask({"candidates": [{"finishReason": "SAFETY"}]}).startswith("API Error"))
check("API key is sent in a header", FakeRequests.headers.get("x-goog-api-key") == "SECRET")
check("API key is never in the URL", "SECRET" not in FakeRequests.url)

if failures:
    print(f"{len(failures)} check(s) failed")
    sys.exit(1)
print("All Gemini response checks passed.")
