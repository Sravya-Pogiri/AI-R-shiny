"""Opens the real app (Streamlit AppTest) at the generation step for one spec, as a user would have set it up."""
import os, re, subprocess
from streamlit.testing.v1 import AppTest
from specs import notes
from toolparser import parse_tar_package
HERE=os.path.dirname(os.path.abspath(__file__)); PROJ=os.path.dirname(HERE)
def load_sources():
    src={}
    for f in os.listdir(os.path.join(HERE,"sources")):
        m=parse_tar_package(open(os.path.join(HERE,"sources",f),"rb").read()); src[m["name"]]=m
    return src
def r_source(pkg,fn):
    code=f'f<-get("{fn}",asNamespace("{pkg}")); cat(paste(deparse(args(f)),collapse=" "),"\\n@@@\\n",sep=""); print(f)'
    o=subprocess.run(["Rscript","-e",code],capture_output=True,text=True,check=True).stdout
    sig,body=o.split("\n@@@\n",1)
    sig=re.sub(r"^function\s*\(|\)\s*NULL\s*$","",re.sub(r"\s+"," ",sig.strip()))
    return sig,"\n".join(l for l in body.splitlines() if not l.startswith(("<bytecode","<environment")))
def open_app(s,src,timeout=60):
    info=src[s["package"]]; mapped=[]; added=[]
    for fn in s["functions"]:
        if fn in info["functions"]: mapped.append(fn); continue
        sig,body=r_source(s["package"],fn); name=f"{fn}({sig})"; g=lambda k: info.get(k,{}).get(fn,"")
        added.append(dict(name=name,description=g("function_docs"),parameters=g("function_params"),usage=g("function_examples"),
                          returns=g("function_returns"),code=body,mapped_package=s["package"])); mapped.append(name)
    at=AppTest.from_file(os.path.join(PROJ,"app_new.py"),default_timeout=timeout); st=at.session_state
    for k,v in dict(authenticated=True,auth_step="done",username="eval",user_plan="Pro",step=3,current_project_id="eval",current_project_name="eval",
        custom_packages_info=[info],added_functions=added,pages_config={s["title"]:{"mapped_functions":mapped,"sub_pages":{}}},
        selected_packages_val=["bslib"]+s["also"],custom_packages_str_val=s["package"],app_prompt_val=notes(s)).items(): st[k]=v
    return at,mapped,added
