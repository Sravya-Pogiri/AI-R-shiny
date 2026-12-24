# Scores one app: Rscript score_app.R app.R spec_id out.json
a <- commandArgs(TRUE); here <- normalizePath(dirname(sub("--file=","",grep("--file=",commandArgs(),value=TRUE)[1])))
.libPaths(c(file.path(here,"rlib"),.libPaths())); suppressPackageStartupMessages({library(jsonlite);library(chromote)})
sp <- Filter(function(s) s$id==a[2], fromJSON(file.path(here,"specs/specs.json"),simplifyVector=FALSE))[[1]]
app <- normalizePath(a[1]); res <- list(spec=sp$id,parses=FALSE,starts=FALSE,runs=FALSE,bad_args=NULL,n_calls=0,numbers=list(),errors=NULL)
T0 <- Sys.time(); tick <- function(k) res$timing[[k]] <<- round(as.numeric(Sys.time()-T0,units="secs"),1)
done <- function(...) { tick("end"); r <- modifyList(res,list(...),keep.null=TRUE); write(toJSON(r,auto_unbox=TRUE,null="null",digits=NA,pretty=TRUE),a[3]); quit(status=0) }
ex <- tryCatch(parse(app,keep.source=FALSE),error=function(e) e)
if (inherits(ex,"error")||!length(ex)) done(errors=paste("parse:",if(length(ex)) conditionMessage(ex) else "empty file"))
res$parses <- TRUE
# --- static check: named arguments that the package function does not have
ns <- asNamespace(sp$package); exported <- getNamespaceExports(ns); bad <- character(); ncalls <- 0
pkg_args <- function() unique(unlist(lapply(ls(ns,all.names=TRUE),function(x) if (is.function(get(x,ns))) names(formals(get(x,ns))))))
methods_formals <- function(fn) { f <- get(fn,ns); fm <- names(formals(f))
  if (any(grepl("UseMethod",deparse(body(f)),fixed=TRUE))) { m <- grep(paste0("^",gsub(".","\\.",fn,fixed=TRUE),"\\."),ls(ns,all.names=TRUE),value=TRUE)
    for (x in m) if (is.function(get(x,ns))) fm <- union(fm,names(formals(get(x,ns)))); if (length(m)) fm <- union(fm,pkg_args()); attr(fm,"dots") <- FALSE } else attr(fm,"dots") <- "..." %in% fm
  fm }
local_defs <- character()
walk <- function(e) { if (is.call(e)) { h <- e[[1]]
    if (identical(h,as.name("<-"))||identical(h,as.name("="))) if (length(e)==3 && is.name(e[[2]]) && is.call(e[[3]]) && identical(e[[3]][[1]],as.name("function"))) local_defs <<- c(local_defs,as.character(e[[2]]))
    fn <- NULL; if (is.name(h)) fn <- as.character(h) else if (is.call(h) && as.character(h[[1]])%in%c("::",":::") && as.character(h[[2]])==sp$package) fn <- as.character(h[[3]])
    if (!is.null(fn) && !fn%in%local_defs) { if (is.call(h) && !exists(fn,ns,inherits=FALSE)) bad <<- c(bad,paste0(fn,"() does not exist"))
      else if (fn%in%unlist(sp$functions) || (is.call(h) && fn%in%exported)) if (is.function(get(fn,ns))) { ncalls <<- ncalls+1; fm <- methods_formals(fn); nm <- setdiff(names(as.list(e))[-1],"")
        if (!attr(fm,"dots")) for (n in nm) if (!any(startsWith(fm,n))) bad <<- c(bad,paste0(fn,"(",n,"=)")) } }
    for (x in as.list(e)) if (!missing(x)) walk(x) } else if (is.pairlist(e)||is.expression(e)) for (x in as.list(e)) if (!missing(x)) walk(x) }
walk(ex); res$bad_args <- as.list(unique(bad)); res$n_calls <- ncalls
# --- reference values, computed directly from the package
suppressPackageStartupMessages(for (p in unlist(c(sp$also,sp$package))) library(p,character.only=TRUE))
for (d in intersect(c("aSAH","DLBCL","ChickEgg"),data(package=sp$package)$results[,"Item"])) data(list=d,package=sp$package)
def <- setNames(lapply(sp$inputs,`[[`,3),sapply(sp$inputs,`[[`,1)); chg <- modifyList(def,sp$changed)
ref <- function(i) { pdf(NULL); on.exit(dev.off()); lapply(sp$outputs,function(x) { capture.output(v <- eval(parse(text=x),list(i=i),globalenv())); unname(as.numeric(v))[1] }) }
tick("static"); R1 <- ref(def); R2 <- ref(chg)
# --- run it
wd <- tempfile("app"); dir.create(wd); file.copy(app,file.path(wd,"app.R")); port <- httpuv::randomPort(); log <- tempfile()
px <- processx::process$new("sandbox-exec",c("-D",paste0("HOME=",Sys.getenv("HOME")),"-f",file.path(here,"sandbox.sb"),"Rscript","-e",
  sprintf("a<-shiny::shinyAppDir('.'); shiny::runApp(a,port=%d,host='127.0.0.1',launch.browser=FALSE)",port)),wd=wd,stdout=log,stderr="2>&1",
  env=c(PATH=Sys.getenv("PATH"),HOME=Sys.getenv("HOME"),TMPDIR=Sys.getenv("TMPDIR"),LANG="en_US.UTF-8",https_proxy=Sys.getenv("EVAL_PROXY"),no_proxy="127.0.0.1,localhost",R_USER_CACHE_DIR=Sys.getenv("EVAL_CACHE"),R_LIBS_USER=paste(.libPaths()[-1],collapse=":")),cleanup_tree=TRUE)
tail_log <- function() paste(tail(readLines(log,warn=FALSE),6),collapse=" | ")
t0 <- Sys.time(); up <- FALSE
while (as.numeric(Sys.time()-t0,units="secs")<45 && px$is_alive()) { up <- tryCatch({ con <- suppressWarnings(url(sprintf("http://127.0.0.1:%d/",port),open="r")); close(con); TRUE },error=function(e) FALSE); if (up) break; Sys.sleep(.3) }
if (!up) { m <- tail_log(); px$kill_tree(); done(errors=paste("did not start:",m)) }
res$starts <- TRUE; tick("up")
b <- ChromoteSession$new(parent=Chromote$new(browser=ChromeRemote$new("127.0.0.1",as.integer(Sys.getenv("EVAL_CHROME_PORT"))))); js <- function(x) b$Runtime$evaluate(x,returnByValue=TRUE,awaitPromise=TRUE)$result$value
b$Page$navigate(sprintf("http://127.0.0.1:%d/",port))
idle <- function(max=25) { t <- Sys.time(); ok <- 0; Sys.sleep(.4)
  while (as.numeric(Sys.time()-t,units="secs")<max) { s <- js("!!(window.Shiny&&Shiny.shinyapp&&Shiny.shinyapp.$socket&&!document.documentElement.classList.contains('shiny-busy')&&![...document.querySelectorAll('.recalculating')].some(e=>e.offsetParent!==null))"); if (isTRUE(js("!!document.querySelector('#shiny-disconnected-overlay')"))) return(FALSE); ok <- if (isTRUE(s)) ok+1 else 0; if (ok>=4) return(TRUE); Sys.sleep(.2) }; FALSE }
collect <- function() { idle(); n <- js("document.querySelectorAll('[data-bs-toggle=tab],[data-toggle=tab],[data-bs-toggle=pill]').length"); out <- list(); errs <- character()
  grab <- function() { x <- fromJSON(js(sprintf("JSON.stringify({err:[...document.querySelectorAll('.shiny-output-error')].filter(e=>e.offsetParent!==null).map(e=>e.id+': '+e.innerText),dead:!!document.querySelector('#shiny-disconnected-overlay'),vals:Object.fromEntries(%s.map(i=>[i,(document.getElementById(i)||{}).innerText||''])),plot:!!document.querySelector('#main_plot img[src]')})",toJSON(names(sp$outputs)))),simplifyVector=TRUE)
    errs <<- union(errs,as.character(unlist(x$err))); if (isTRUE(x$dead)) errs <<- union(errs,"session crashed"); for (k in names(x$vals)) if (nzchar(trimws(x$vals[[k]]))) out[[k]] <<- trimws(x$vals[[k]]); if (isTRUE(x$plot)) out$main_plot <<- TRUE }
  grab(); for (k in seq_len(n)-1) { js(sprintf("document.querySelectorAll('[data-bs-toggle=tab],[data-toggle=tab],[data-bs-toggle=pill]')[%d].click()",k)); idle(10); grab() }
  list(v=out,e=errs) }
tick("page"); c1 <- collect(); tick("first")
set <- js(sprintf("(()=>{const v=%s,miss=[];for(const k in v){const e=document.getElementById(k);const b=e&&$(e).data('shiny-input-binding');if(!b){miss.push(k);continue}b.setValue(e,v[k]);$(e).trigger('change').trigger('input')}return JSON.stringify(miss)})()",toJSON(sp$changed,auto_unbox=TRUE)))
Sys.sleep(1); c2 <- collect(); m <- tail_log(); try(b$close(),silent=TRUE); px$kill_tree()
num <- function(x) { if (is.null(x)) return(NA_real_); suppressWarnings(as.numeric(gsub("\u2212","-",regmatches(x,regexpr("[-\u2212]?[0-9]*\\.?[0-9]+([eE][-+]?[0-9]+)?",x))[1]))) }
cmp <- function(sc,R,v) lapply(names(R),function(k) { g <- num(v[[k]]); list(scenario=sc,output=k,expected=R[[k]],shown=if(is.null(v[[k]])) NA else substr(v[[k]],1,80),match=!is.na(g)&&abs(g-R[[k]])<=1.0e-4) })
res$numbers <- c(cmp("default",R1,c1$v),cmp("changed",R2,c2$v))
missing <- setdiff(c(names(sp$outputs),if(isTRUE(sp$plot)) "main_plot"),names(c1$v))
errs <- unique(c(c1$e,c2$e,if(length(missing)) paste("no output shown:",paste(missing,collapse=", ")),if(nzchar(set)&&set!="[]") paste("missing inputs:",set)))
done(runs=length(errs)==0,errors=if(length(errs)) paste(substr(errs,1,300),collapse=" || ") else NULL,log=if(length(errs)) m else NULL)
