"""Builds both prompts for every spec.
Full tool: runs the REAL app (Streamlit AppTest), clicks Generate, and captures the request it would send. No network.
Plain prompt: same specification text, packages and function names, without extracted source, knowledge base or rules."""
import json, os, re, shutil, subprocess, sys, tempfile, hashlib
HERE=os.path.dirname(os.path.abspath(__file__)); PROJ=os.path.dirname(HERE)
sys.path[:0]=[HERE,PROJ]
from specs import SPECS, notes
os.environ.update(SUPABASE_URL="",SUPABASE_KEY="",GEMINI_API_KEY="not-a-key",GEMINI_MODEL=os.environ.get("EVAL_MODEL",""))
wd=tempfile.mkdtemp(); shutil.copy(os.path.join(PROJ,"SHINY_KNOWLEDGE_BASE.md"),wd); os.chdir(wd)
import requests
from tooluser import load_sources, open_app
cap={}
class Fake:
    ok=True; status_code=200; text="{}"
    def raise_for_status(self): pass
    def json(self): return {"candidates":[{"content":{"parts":[{"text":"# captured"}]}}]}
def fake_post(url,headers=None,json=None,timeout=None,**k):
    cap.update(url=url.split("?")[0],payload=json,timeout=timeout); return Fake()
requests.post=fake_post
src=load_sources()
os.makedirs(os.path.join(HERE,"prompts"),exist_ok=True); report=[]
for s in SPECS:
    at,mapped,added=open_app(s,src)
    cap.clear(); at.run()
    # The app's own daily quota counts locally; clear it so 16 captures are not blocked.
    if os.path.exists("token_usage.json"): os.unlink("token_usage.json")
    [b for b in at.button if "Generate R Shiny Code" in b.label][0].click().run()
    assert cap, (s["id"],[e.value for e in at.error])
    full=cap["payload"]; ftxt=full["contents"][0]["parts"][0]["text"]
    assert notes(s) in ftxt and all(f in ftxt for f in s["functions"])
    pkgs=["shiny","bslib"]+s["also"]+[s["package"]]
    plain=(f"Generate a complete, single-file R Shiny application.\n\nTab: '{s['title']}' (uses functions: "+", ".join(f"`{f}`" for f in s["functions"])+f" from the R package `{s['package']}`)\n\nLoad and use only these R packages: {', '.join(pkgs)}.\n\n{notes(s)}")
    base={"contents":[{"role":"user","parts":[{"text":plain}]}],"systemInstruction":{"parts":[{"text":"You are a senior R Shiny developer. Output only the complete R code of the app, with no explanation."}]},"generationConfig":dict(full["generationConfig"])}
    out=dict(spec=s["id"],url=cap["url"],timeout=cap["timeout"],full=full,plain=base,manual_entry=[a["name"].split("(")[0] for a in added])
    json.dump(out,open(os.path.join(HERE,"prompts",s["id"]+".json"),"w"),indent=1)
    size=lambda p:len(json.dumps(p))//4
    report.append((s["id"],size(full),size(base),out["manual_entry"]))
json.dump(SPECS,open(os.path.join(HERE,"specs","specs.json"),"w"),indent=1)
for r in report: print("%-22s full~%6d tokens  plain~%4d tokens  manual: %s"%r)
print("endpoint:",cap["url"],"| app timeout:",cap["timeout"])
