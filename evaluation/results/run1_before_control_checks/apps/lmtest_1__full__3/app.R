library(shiny)
library(bslib)
library(lmtest)

ui <- page_sidebar(
  title = "Regression diagnostics",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Model Configuration",
    selectInput("predictor", "Predictor Variable", choices = c("hp", "wt", "disp"), selected = "hp"),
    selectInput("alternative", "DW Alternative Hypothesis", choices = c("greater", "two.sided", "less"), selected = "greater"),
    helpText("The response variable is mpg.")
  ),
  layout_columns(
    col_widths = c(6, 6),
    card(
      card_header("Studentized Breusch-Pagan Test Statistic"),
      card_body(
        div(style = "font-size: 28px; font-weight: bold; text-align: center; padding: 20px;",
            textOutput("bp_stat"))
      )
    ),
    card(
      card_header("Durbin-Watson Test p-value"),
      card_body(
        div(style = "font-size: 28px; font-weight: bold; text-align: center; padding: 20px;",
            textOutput("dw_p"))
      )
    )
  ),
  card(
    card_header("Model Summary & Diagnostics Overview"),
    card_body(
      verbatimTextOutput("model_summary")
    )
  )
)

server <- function(input, output, session) {
  
  # Reactive linear model fit based on selected predictor
  fitted_model <- reactive({
    req(input$predictor)
    # Fit mpg on the chosen single predictor from mtcars
    formula_str <- paste("mpg ~", input$predictor)
    lm(as.formula(formula_str), data = mtcars)
  })
  
  # Breusch-Pagan test calculation
  bp_result <- reactive({
    mod <- fitted_model()
    # lmtest::bptest using formula or fitted lm object
    lmtest::bptest(mod)
  })
  
  # Durbin-Watson test calculation
  dw_result <- reactive({
    mod <- fitted_model()
    alt <- input$alternative
    # lmtest::dwtest with specified alternative
    lmtest::dwtest(mod, alternative = alt)
  })
  
  # Output: BP Test Statistic (rounded to 4 decimal places, no label)
  output$bp_stat <- renderText({
    res <- bp_result()
    req(res$statistic)
    round(as.numeric(res$statistic), 4)
  })
  
  # Output: DW Test p-value (rounded to 4 decimal places, no label)
  output$dw_p <- renderText({
    res <- dw_result()
    req(res$p.value)
    round(as.numeric(res$p.value), 4)
  })
  
  # Output: Complete model summary
  output$model_summary <- renderPrint({
    summary(fitted_model())
  })
}

shinyApp(ui, server)