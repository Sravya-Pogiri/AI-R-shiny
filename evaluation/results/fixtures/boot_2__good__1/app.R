library(shiny)
library(bslib)
library(boot)
ui<-page_fluid(numericInput("conf_level","conf_level",0.95),textOutput("lower"),textOutput("upper"))
server<-function(input,output,session){
output$lower<-renderText({i<-reactiveValuesToList(input);sprintf("%.4f",abc.ci(city,function(d,w) sum(d$x*w)/sum(d$u*w),conf=i$conf_level)[2])})
output$upper<-renderText({i<-reactiveValuesToList(input);sprintf("%.4f",abc.ci(city,function(d,w) sum(d$x*w)/sum(d$u*w),conf=i$conf_level)[3])})
}
shinyApp(ui,server)
