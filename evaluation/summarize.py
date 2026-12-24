"""results/summary.md and results/scores.csv from the scored apps. Intervals resample packages, since apps from one package are related."""
import csv, json, os, random, statistics as st
HERE=os.path.dirname(os.path.abspath(__file__)); D=os.path.join(HERE,"results","apps"); rows=[]
grp={s["id"]:(s["package"],s["group"],len(s["outputs"])*2) for s in json.load(open(os.path.join(HERE,"specs","specs.json")))}
for n in sorted(os.listdir(D)):
    d=os.path.join(D,n)
    if not os.path.exists(os.path.join(d,"score.json")): continue
    g=json.load(open(os.path.join(d,"gen.json"))); s=json.load(open(os.path.join(d,"score.json"))); p,gr,total=grp[g["spec"]]
    m=sum(x["match"] for x in s["numbers"])
    rows.append(dict(spec=g["spec"],package=p,group=gr,condition=g["condition"],rep=g["rep"],runs=int(s["runs"]),numbers_correct=m/total,fully_correct=int(s["runs"] and m==total),args_ok=int(s["parses"] and not s["bad_args"]),over_60s=int(g["over_app_timeout"]),finish=g["finish"],model=g["model"],seconds=g["seconds"],errors=(s["errors"] or "")[:300]))
un=[n for n in os.listdir(D) if os.path.exists(os.path.join(D,n,"gen.json")) and not os.path.exists(os.path.join(D,n,"score.json"))]
if un: print(f"WARNING: {len(un)} generated apps have no score and are left out: {un}")
if not rows: raise SystemExit("No scored apps yet.")
with open(os.path.join(HERE,"results","scores.csv"),"w",newline="") as f: w=csv.DictWriter(f,rows[0]); w.writeheader(); w.writerows(rows)
M=[("runs","Runs without edits (main result)"),("numbers_correct","Numbers match the package"),("fully_correct","Runs and every number correct"),("args_ok","Only real function arguments"),("over_60s","Slower than the app's 60 s limit")]
def mean(rs,k): return 100*st.mean(r[k] for r in rs) if rs else float("nan")
def diff(rs,k): return mean([r for r in rs if r["condition"]=="full"],k)-mean([r for r in rs if r["condition"]=="plain"],k)
pk=sorted({r["package"] for r in rows}); rnd=random.Random(2027); by={p:[r for r in rows if r["package"]==p] for p in pk}
def ci(k):
    v=sorted(diff([r for p in rnd.choices(pk,k=len(pk)) for r in by[p]],k) for _ in range(4000)); return v[100],v[3899]
L=[f"# Results\n\n{len(rows)} of {len(grp)*6} planned apps, {len(pk)} packages. Model served: {', '.join(sorted({str(r['model']) for r in rows}))}\n","| Measure | Full tool | Plain prompt | Difference (95% interval) |","|---|---|---|---|"]
for k,t in M:
    a,b=[mean([r for r in rows if r["condition"]==c],k) for c in ("full","plain")]; lo,hi=ci(k) if len(pk)>1 else (float("nan"),)*2
    L.append(f"| {t} | {a:.0f}% | {b:.0f}% | {a-b:+.0f} points ({lo:+.0f} to {hi:+.0f}) |")
L+=["\n| Package | Type | Full: runs | Plain: runs | Full: numbers | Plain: numbers |","|---|---|---|---|---|---|"]
for p in pk:
    F,P=[[r for r in by[p] if r["condition"]==c] for c in ("full","plain")]
    L.append(f"| {p} | {by[p][0]['group']} | {sum(r['runs'] for r in F)}/{len(F)} | {sum(r['runs'] for r in P)}/{len(P)} | {mean(F,'numbers_correct'):.0f}% | {mean(P,'numbers_correct'):.0f}% |")
open(os.path.join(HERE,"results","summary.md"),"w").write("\n".join(L)+"\n"); print("\n".join(L))
