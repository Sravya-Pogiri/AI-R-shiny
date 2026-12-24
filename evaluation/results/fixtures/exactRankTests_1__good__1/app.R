library(shiny)
library(bslib)
library(exactRankTests)
ui<-page_fluid(textInput("x_values","x_values","1.1,2.2,3.3,4.1"),textInput("y_values","y_values","2.5,3.9,5,6.1,7"),textOutput("p_value"),textOutput("difference"))
server<-function(input,output,session){
output$p_value<-renderText({i<-reactiveValuesToList(input);sprintf("%.4f",wilcox.exact(as.numeric(strsplit(i$x_values, ",")[[1]]),as.numeric(strsplit(i$y_values, ",")[[1]]),conf.int=TRUE)$p.value)})
output$difference<-renderText({i<-reactiveValuesToList(input);sprintf("%.4f",unname(wilcox.exact(as.numeric(strsplit(i$x_values, ",")[[1]]),as.numeric(strsplit(i$y_values, ",")[[1]]),conf.int=TRUE)$estimate))})
}
shinyApp(ui,server)
