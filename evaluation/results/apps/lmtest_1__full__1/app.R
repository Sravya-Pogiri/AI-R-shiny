library(shiny)
library(bslib)
library(lmtest)

ui <- page_sidebar(
  title = "Regression Diagnostics (lmtest)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Model Controls",
    selectInput("predictor", "Predictor Variable", choices = c("hp", "wt", "disp"), selected = "hp"),
    selectInput("alternative", "D-W Alternative Hypothesis", choices = c("greater", "two.sided", "less"), selected = "greater")
  ),
  navset_card_tab(
    nav_panel(
      "Regression diagnostics",
      layout_columns(
        col_widths = c(6, 6),
        card(
          card_header("Studentized Breusch-Pagan Statistic"),
          card_body(
            h3(textOutput("bp_stat", container = span), class = "text-primary text-center my-4")
          )
        ),
        card(
          card_header("Durbin-Watson Test p-value"),
          card_body(
            h3(textOutput("dw_p", container = span), class = "text-success text-center my-4")
          )
        )
      ),
      card(
        card_header("Fitted Model Summary"),
        card_body(
          verbatimTextOutput("model_summary")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  fitted_model <- reactive({
    req(input$predictor)
    validate(
      need(input$predictor %in% names(mtcars), "Selected predictor is not available in mtcars dataset.")
    )
    formula_str <- paste("mpg ~", input$predictor)
    lm(as.formula(formula_str), data = mtcars)
  })
  
  bp_result <- reactive({
    model <- fitted_model()
    # Using lmtest::bptest with studentize = TRUE per specification
    lmtest::bptest(model, studentize = TRUE)
  })
  
  dw_result <- reactive({
    model <- fitted_model()
    req(input$alternative)
    # Using lmtest::dwtest with user-selected alternative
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

shinyApp(ui = ui, server = server)