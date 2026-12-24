"""Sends the frozen prompts to Gemini. Resumable: finished apps are skipped, failures of the network are retried.
Usage: generate.py [--package NAME] [--reps 3]    Reads GEMINI_API_KEY from ../.env. Never prints it."""
import argparse, json, os, random, sys, time
from concurrent.futures import ThreadPoolExecutor
import requests
from dotenv import dotenv_values
HERE=os.path.dirname(os.path.abspath(__file__))
a=argparse.ArgumentParser(); a.add_argument("--package"); a.add_argument("--reps",type=int,default=3); a.add_argument("--workers",type=int,default=3); a=a.parse_args()
KEY=(dotenv_values(os.path.join(HERE,"..",".env")).get("GEMINI_API_KEY") or "").strip()
if not KEY: sys.exit("GEMINI_API_KEY is blank in ../.env")
src=open(os.path.join(HERE,"..","app_new.py")).read(); ns={}
exec(src[src.index("def clean_r_code"):src.index("# ---",src.index("def clean_r_code"))],ns)   # the app's own output cleaner
specs=json.load(open(os.path.join(HERE,"specs","specs.json")))
jobs=[(s["id"],c,r) for s in specs if a.package in (None,s["package"]) for r in range(1,a.reps+1) for c in ("full","plain")]
random.Random(1).shuffle(jobs)
def run(job):
    sid,cond,rep=job; d=os.path.join(HERE,"results","apps",f"{sid}__{cond}__{rep}")
    if os.path.exists(os.path.join(d,"gen.json")): return None
    p=json.load(open(os.path.join(HERE,"prompts",sid+".json"))); os.makedirs(d,exist_ok=True)
    for attempt in range(6):
        t=time.time()
        try: r=requests.post(p["url"],headers={"x-goog-api-key":KEY},json=p[cond],timeout=240)
        except requests.RequestException as e: err=type(e).__name__; time.sleep(10*(attempt+1)); continue
        if r.status_code==200: break
        err=f"HTTP {r.status_code}: {r.text[:300]}"
        if r.status_code not in (429,500,502,503,504): return f"{job}: {err}"
        time.sleep(15*(attempt+1))
    else: return f"{job}: gave up, {err}"
    j=r.json(); sec=time.time()-t; c=(j.get("candidates") or [{}])[0]
    # Gemini may split one answer into several parts. Join them, for both conditions.
    parts=[x.get("text","") for x in ((c.get("content") or {}).get("parts") or []) if not x.get("thought")]; text="".join(parts)
    json.dump(j,open(os.path.join(d,"response.json"),"w"))
    open(os.path.join(d,"raw.txt"),"w").write(text); open(os.path.join(d,"app.R"),"w").write(ns["clean_r_code"](text))
    json.dump(dict(spec=sid,condition=cond,rep=rep,seconds=round(sec,1),over_app_timeout=sec>p["timeout"],finish=c.get("finishReason"),parts=len(parts),usage=j.get("usageMetadata"),model=j.get("modelVersion")),open(os.path.join(d,"gen.json"),"w"),indent=1)
    return f"{sid} {cond} {rep}: {sec:.0f}s {c.get('finishReason')}"
fail=0
with ThreadPoolExecutor(a.workers) as ex:
    for m in ex.map(run,jobs):
        if m: print(m,flush=True); fail+=("HTTP" in m or "gave up" in m)
sys.exit(1 if fail else 0)
