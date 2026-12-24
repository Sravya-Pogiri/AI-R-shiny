library(shiny)
library(bslib)
library(IntroStats)
ui<-page_fluid(theme=bs_theme(version=5,base_font=font_google("Inter")),numericInput("r1","r1",15),numericInput("n1","n1",50),numericInput("r2","r2",25),numericInput("n2","n2",50),numericInput("conf_level","conf_level",0.95),textOutput("chisq"),textOutput("ci_lower"))
server<-function(input,output,session){
output$chisq<-renderText({i<-reactiveValuesToList(input);sprintf("%.4f",unname(chisq.two.p(r1=i$r1,n1=i$n1,r2=i$r2,n2=i$n2,correct=TRUE)$chisq))})
output$ci_lower<-renderText({i<-reactiveValuesToList(input);sprintf("%.4f",ci.p(r=i$r1,n=i$n1,conflev=i$conf_level,method='Wilson Score')[1])})
}
shinyApp(ui,server)
