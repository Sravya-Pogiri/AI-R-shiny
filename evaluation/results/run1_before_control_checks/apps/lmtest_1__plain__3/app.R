library(shiny)
library(bslib)
library(lmtest)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "flatly"),
  titlePanel("Regression Diagnostics"),
  layout_sidebar(
    sidebar = sidebar(
      selectInput("predictor", "Predictor:", choices = c("hp", "wt", "disp"), selected = "hp"),
      selectInput("alternative", "DW Alternative:", choices = c("greater", "two.sided", "less"), selected = "greater")
    ),
    card(
      card_header("Breusch-Pagan Test (Studentized Statistic)"),
      card_body(
        textOutput("bp_stat")
      )
    ),
    card(
      card_header("Durbin-Watson Test (p-value)"),
      card_body(
        textOutput("dw_p")
      )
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
    bp <- bptest(mod, studentize = TRUE)
    round(unname(bp$statistic), 4)
  })
  
  output$dw_p <- renderText({
    mod <- model()
    dw <- dwtest(mod, alternative = input$alternative)
    round(unname(dw$p.value), 4)
  })
}

shinyApp(ui = ui, server = server)