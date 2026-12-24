"""Scores every generated app, two at a time. Usage: score_all.py [apps_dir]. Skips apps already scored."""
import json, os, shutil, socket, subprocess, sys, tempfile, time, urllib.request
from concurrent.futures import ThreadPoolExecutor
import fontproxy
HERE=os.path.dirname(os.path.abspath(__file__)); D=os.path.abspath(sys.argv[1]) if len(sys.argv)>1 else os.path.join(HERE,"results","apps")
def one(n):
    # A browser hiccup is the scorer's fault, not the app's: retry, and never record it as a failed app.
    for _ in range(3):
        m=attempt(n)
        if not (m and m.startswith("SCORER FAILED")): return m
    return m
def attempt(n):
    d=os.path.join(D,n); o=os.path.join(d,"score.json")
    if not os.path.exists(os.path.join(d,"app.R")) or os.path.exists(o): return
    try: p=subprocess.run(["Rscript",os.path.join(HERE,"score_app.R"),os.path.join(d,"app.R"),n.split("__")[0],o],capture_output=True,text=True,timeout=180); e=p.stderr[-400:]
    except subprocess.TimeoutExpired: e="scorer timeout"
    if not os.path.exists(o): return f"SCORER FAILED {n}: {e}"
    s=json.load(open(o)); return f"{n}: runs={s['runs']} numbers={sum(x['match'] for x in s['numbers'])}/{len(s['numbers'])} bad_args={s['bad_args']} {(s['errors'] or '')[:160]}"
# One private headless Chrome shared by all runs; it can only reach this computer.
with socket.socket() as k: k.bind(("127.0.0.1",0)); port=k.getsockname()[1]
prof=tempfile.mkdtemp(); cache=tempfile.mkdtemp(); os.environ.update(EVAL_PROXY=f"http://127.0.0.1:{fontproxy.start()}",EVAL_CACHE=cache); os.environ["EVAL_CHROME_PORT"]=str(port)
chrome=subprocess.Popen(["/Applications/Google Chrome.app/Contents/MacOS/Google Chrome","--headless=new",f"--remote-debugging-port={port}",f"--user-data-dir={prof}","--no-first-run","--disable-extensions","--disable-background-networking","--window-size=1300,1000","--host-resolver-rules=MAP * ~NOTFOUND , EXCLUDE 127.0.0.1","about:blank"],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
try:
    for _ in range(120):
        try: urllib.request.urlopen(f"http://127.0.0.1:{port}/json/version",timeout=1).read(); break
        except OSError: time.sleep(.5)
    else: sys.exit("Chrome did not start")
    t=time.time()
    with ThreadPoolExecutor(2) as ex:
        for m in ex.map(one,sorted(os.listdir(D))):
            if m: print(m,flush=True)
    print(f"scoring took {time.time()-t:.0f}s")
finally:
    chrome.terminate(); chrome.wait(20); shutil.rmtree(prof,ignore_errors=True); shutil.rmtree(cache,ignore_errors=True)
