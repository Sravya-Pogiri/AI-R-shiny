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
      h4("Studentized Breusch-Pagan Statistic:"),
      textOutput("bp_stat"),
      h4("Durbin-Watson p-value:"),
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
  
  output$bp_stat <- renderText({
    mod <- model()
    bp <- bptest(mod)
    round(unname(bp$statistic), 4)
  })
  
  output$dw_p <- renderText({
    mod <- model()
    dw <- dwtest(mod, alternative = input$alternative)
    round(dw$p.value, 4)
  })
  
}

shinyApp(ui = ui, server = server)