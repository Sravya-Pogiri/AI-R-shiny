library(shiny)
library(bslib)
library(exactRankTests)
ui<-page_fluid(textInput("x_values","x_values","1,2,3,4"),textInput("y_values","y_values","3,5,6,7,8"),selectInput("alternative","alternative",c("two.sided","less","greater"),"less"),textOutput("statistic"),textOutput("p_value"))
server<-function(input,output,session){
output$statistic<-renderText({i<-reactiveValuesToList(input);sprintf("%.4f",unname(perm.test(as.numeric(strsplit(i$x_values, ",")[[1]]),as.numeric(strsplit(i$y_values, ",")[[1]]),alternative=i$alternative,exact=TRUE)$statistic))})
output$p_value<-renderText({i<-reactiveValuesToList(input);sprintf("%.4f",perm.test(as.numeric(strsplit(i$x_values, ",")[[1]]),as.numeric(strsplit(i$y_values, ",")[[1]]),alternative=i$alternative,exact=TRUE)$p.value)})
}
shinyApp(ui,server)
