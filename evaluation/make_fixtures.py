"""Known-good app per spec, plus broken ones the scorer must catch. For checking the scorer only, never counted as results."""
import json, os
HERE=os.path.dirname(os.path.abspath(__file__)); D=os.path.join(HERE,"results","fixtures")
S={s["id"]:s for s in json.load(open(os.path.join(HERE,"specs","specs.json")))}
PLOT={"survival_1":"plot(survfit(Surv(time,status)~1,data=subset(lung,age<=i$max_age)))","pROC_1":"plot(roc(aSAH$outcome,aSAH[[i$marker]],quiet=TRUE))",
"maxstat_1":"plot(maxstat.test(as.formula(paste('Surv(time,cens)~',i$marker)),data=DLBCL,smethod='LogRank',pmethod=i$pmethod))",
"HypothesisTesting_1":S["HypothesisTesting_1"]["outputs"]["p_value"],"HypothesisTesting_2":S["HypothesisTesting_2"]["outputs"]["p_value"]}
def app(s,tabs=False):
    q=json.dumps; ui=[]
    for id_,k,d,x in s["inputs"]:
        ui.append({"numeric":f'numericInput("{id_}","{id_}",{d})',"text":f'textInput("{id_}","{id_}","{d}")',"select":f'selectInput("{id_}","{id_}",c({",".join(q(v) for v in (x or []))}),"{d}")'}[k])
    outs=[f'textOutput("{o}")' for o in s["outputs"]]; pl=['plotOutput("main_plot")'] if s["plot"] else []
    if pl: outs=[f'navset_card_tab(nav_panel("Numbers",{",".join(outs)}),nav_panel("Plot",{pl[0]}))']   # plot hidden in a second tab on purpose
    srv="".join(f'output${o}<-renderText({{i<-reactiveValuesToList(input);sprintf("%.4f",{e})}})\n' for o,e in s["outputs"].items())
    if pl: srv+=f'output$main_plot<-renderPlot({{i<-reactiveValuesToList(input);{PLOT[s["id"]]}}})\n'
    data="".join(f'data({d},package="{s["package"]}")\n' for d in {"pROC":["aSAH"],"maxstat":["DLBCL"],"lmtest":["ChickEgg"]}.get(s["package"],[]))
    libs="".join(f"library({p})\n" for p in ["shiny","bslib"]+s["also"]+[s["package"]])
    return f"{libs}{data}ui<-page_fluid({','.join(ui+outs)})\nserver<-function(input,output,session){{\n{srv}}}\nshinyApp(ui,server)\n"
def put(n,code): d=os.path.join(D,n); os.makedirs(d,exist_ok=True); open(os.path.join(d,"app.R"),"w").write(code)
for k,s in S.items(): put(f"{k}__good__1",app(s))
g=app(S["IntroStats_1"]); h=app(S["HypothesisTesting_1"])
B={"syntax":g.replace("shinyApp(ui,server)","shinyApp(ui,server"),
"missingpkg":"library(notARealPackage)\n"+g,
"badarg":g.replace("x1bar=i$mean1","mean1=i$mean1"),
"wrongnumber":g.replace("i$equal_var=='yes'","TRUE"),
"crash":g.replace("server<-function(input,output,session){","server<-function(input,output,session){observe({stop('boom')})\n"),
"missinginput":g.replace('numericInput("mean2"','numericInput("m2"').replace("i$mean2","i$m2")}
for n,c in B.items(): assert c!=g; put(f"IntroStats_1__bad_{n}__1",c)
put("HypothesisTesting_1__bad_hiddenploterror__1",h.replace("output$main_plot<-renderPlot({","output$main_plot<-renderPlot({stop('hidden');"))
f=app(S["IntroStats_2"])
put("IntroStats_2__good_bootswatch__1",f.replace("page_fluid(",'page_fluid(theme=bs_theme(version=5,bootswatch="flatly"),'))
put("IntroStats_2__good_googlefont__1",f.replace("page_fluid(",'page_fluid(theme=bs_theme(version=5,base_font=font_google("Inter")),'))
put("maxstat_1__bad_genericarg__1",app(S["maxstat_1"]).replace("pmethod=","pvalue_method="))
