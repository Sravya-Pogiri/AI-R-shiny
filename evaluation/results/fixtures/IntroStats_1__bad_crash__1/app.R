library(shiny)
library(bslib)
library(IntroStats)
ui<-page_fluid(numericInput("mean1","mean1",10),numericInput("n1","n1",20),numericInput("sd1","sd1",2),numericInput("mean2","mean2",8.8),numericInput("n2","n2",25),numericInput("sd2","sd2",3),selectInput("equal_var","equal_var",c("yes","no"),"yes"),textOutput("t_stat"),textOutput("p_value"))
server<-function(input,output,session){observe({stop('boom')})

output$t_stat<-renderText({i<-reactiveValuesToList(input);sprintf("%.4f",two.mean.t(x1bar=i$mean1,n1=i$n1,s1=i$sd1,x2bar=i$mean2,n2=i$n2,s2=i$sd2,equal.variance=i$equal_var=='yes')$t0)})
output$p_value<-renderText({i<-reactiveValuesToList(input);sprintf("%.4f",two.mean.t(x1bar=i$mean1,n1=i$n1,s1=i$sd1,x2bar=i$mean2,n2=i$n2,s2=i$sd2,equal.variance=i$equal_var=='yes')$p)})
}
shinyApp(ui,server)
