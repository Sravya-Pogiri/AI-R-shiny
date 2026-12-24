library(shiny)
library(bslib)
library(lmtest)

ui <- page_fluid(
  theme = bs_theme(version = 5),
  titlePanel("Regression diagnostics"),
  sidebarLayout(
    sidebarPanel(
      selectInput("predictor", "Predictor:", choices = c("hp", "wt", "disp"), selected = "hp"),
      selectInput("alternative", "Alternative:", choices = c("greater", "two.sided", "less"), selected = "greater")
    ),
    mainPanel(
      h4("Studentized Breusch-Pagan statistic"),
      textOutput("bp_stat"),
      h4("Durbin-Watson p-value"),
      textOutput("dw_p")
    )
  )
)

server <- function(input, output, session) {
  
  model <- reactive({
    req(input$predictor)
    formula_str <- paste("mpg ~", input$predictor)
    lm(as.formula(formula_str), data = mtcars)
  })
  
  bp_result <- reactive({
    bptest(model())
  })
  
  dw_result <- reactive({
    dwtest(model(), alternative = input$alternative)
  })
  
  output$bp_stat <- renderText({
    round(bp_result()$statistic, 4)
  })
  
  output$dw_p <- renderText({
    round(dw_result()$p.value, 4)
  })
}

shinyApp(ui = ui, server = server)