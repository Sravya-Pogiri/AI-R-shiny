library(shiny)
library(bslib)
library(lmtest)

ui <- page_sidebar(
  title = "Regression diagnostics",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Model Controls",
    selectInput("predictor", "Predictor", choices = c("hp", "wt", "disp"), selected = "hp"),
    selectInput("alternative", "Alternative Hypothesis", choices = c("greater", "two.sided", "less"), selected = "greater"),
    helpText("Select a predictor from mtcars to fit mpg ~ predictor. Results update automatically.")
  ),
  layout_columns(
    col_widths = c(6, 6),
    card(
      card_header("Studentized Breusch-Pagan Statistic"),
      card_body(
        div(style = "font-size: 24px; font-weight: bold; text-align: center; padding: 20px;",
            textOutput("bp_stat"))
      )
    ),
    card(
      card_header("Durbin-Watson Test p-value"),
      card_body(
        div(style = "font-size: 24px; font-weight: bold; text-align: center; padding: 20px;",
            textOutput("dw_p"))
      )
    )
  ),
  card(
    card_header("Model Summary"),
    card_body(
      verbatimTextOutput("model_summary")
    )
  )
)

server <- function(input, output, session) {
  
  fitted_model <- reactive({
    req(input$predictor)
    formula_str <- paste("mpg ~", input$predictor)
    lm(as.formula(formula_str), data = mtcars)
  })
  
  bp_result <- reactive({
    model <- fitted_model()
    lmtest::bptest(model)
  })
  
  dw_result <- reactive({
    model <- fitted_model()
    lmtest::dwtest(model, alternative = input$alternative)
  })
  
  output$bp_stat <- renderText({
    res <- bp_result()
    req(res$statistic)
    round(as.numeric(res$statistic), 4)
  })
  
  output$dw_p <- renderText({
    res <- dw_result()
    req(res$p.value)
    round(as.numeric(res$p.value), 4)
  })
  
  output$model_summary <- renderPrint({
    summary(fitted_model())
  })
}

shinyApp(ui, server)