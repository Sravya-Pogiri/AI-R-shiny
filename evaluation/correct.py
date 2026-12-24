"""Full tool only: replays each saved first answer through the real app, which checks it and may ask the model once for a correction.
The app's final code becomes app.R; the first version is kept as app_first.R. Resumable.
Usage: correct.py SHARD SHARDS"""
import json, os, shutil, sys, tempfile, time
HERE=os.path.dirname(os.path.abspath(__file__)); PROJ=os.path.dirname(HERE); sys.path[:0]=[HERE,PROJ]
from dotenv import dotenv_values
KEY=(dotenv_values(os.path.join(PROJ,".env")).get("GEMINI_API_KEY") or "").strip()
os.environ.update(SUPABASE_URL="",SUPABASE_KEY="",GEMINI_API_KEY=KEY,GEMINI_MODEL="")
wd=tempfile.mkdtemp(); shutil.copy(os.path.join(PROJ,"SHINY_KNOWLEDGE_BASE.md"),wd); os.chdir(wd)
import requests
from tooluser import load_sources, open_app
real=requests.post; D=os.path.join(HERE,"results","apps"); shard,shards=int(sys.argv[1]),int(sys.argv[2])
specs={s["id"]:s for s in json.load(open(os.path.join(HERE,"specs","specs.json")))}; src=load_sources(); failed=0
for n in sorted(x for x in os.listdir(D) if "__full__" in x)[shard::shards]:
    d=os.path.join(D,n); gp=os.path.join(d,"gen.json")
    if not os.path.exists(gp): continue
    g=json.load(open(gp))
    if "corrected" in g: continue
    p=json.load(open(os.path.join(HERE,"prompts",g["spec"]+".json"))); calls=[]
    class Saved:
        ok=True; status_code=200; text="{}"
        def raise_for_status(self): pass
        def json(self): return json.load(open(os.path.join(d,"response.json")))
    def post(url,headers=None,json=None,timeout=None,**k):
        if not calls:
            calls.append(None); assert json==p["full"],"prompt differs from the frozen one"; return Saved()
        for a in range(6):   # as in generate.py: rate limits are waited out, so they do not count against the tool
            r=real(url,headers=headers,json=json,timeout=240)
            if r.status_code not in (429,500,502,503,504): break
            time.sleep(15*(a+1))
        calls.append((r,json["contents"][0]["parts"][0]["text"].split("### PROBLEMS TO FIX",1)[-1].split("\n\nReturn the complete",1)[0])); return r
    requests.post=post
    if os.path.exists("token_usage.json"): os.unlink("token_usage.json")
    at,_,_=open_app(specs[g["spec"]],src,900); at.run()
    [b for b in at.button if "Generate R Shiny Code" in b.label][0].click().run()
    if not calls or at.exception or "generated_code" not in at.session_state or (len(calls)>1 and not calls[1][0].ok):
        failed+=1; print(n,"FAILED",[str(e.value)[:200] for e in list(at.error)+list(at.exception)],[c[0].status_code for c in calls[1:]],flush=True); continue
    first=open(os.path.join(d,"app.R")).read(); final=at.session_state["generated_code"]
    open(os.path.join(d,"app_first.R"),"w").write(first); open(os.path.join(d,"app.R"),"w").write(final)
    if len(calls)>1: json.dump(calls[1][0].json(),open(os.path.join(d,"response_correction.json"),"w"))
    g.update(corrected=len(calls)>1,code_changed=first.strip()!=final.strip(),problems=calls[1][1].strip() if len(calls)>1 else "",warnings=[w.value for w in at.warning])
    json.dump(g,open(gp,"w"),indent=1); print(n,"correction asked:",g["corrected"],"code changed:",g["code_changed"],g["problems"][:200].replace("\n"," "),flush=True)
sys.exit(1 if failed else 0)
