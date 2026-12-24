library(shiny)
library(bslib)
library(lmtest)

ui <- page_sidebar(
  title = "Regression Diagnostics (mtcars)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Model Controls",
    selectInput("predictor", "Predictor Variable", choices = c("hp", "wt", "disp"), selected = "hp"),
    selectInput("alternative", "D-W Alternative Hypothesis", choices = c("greater", "two.sided", "less"), selected = "greater"),
    helpText("Note: Models fit mpg on the selected predictor.")
  ),
  navset_card_tab(
    nav_panel(
      "Regression diagnostics",
      layout_columns(
        col_widths = c(6, 6),
        card(
          card_header("Studentized Breusch-Pagan Statistic"),
          card_body(
            div(style = "font-size: 2rem; font-weight: bold; text-align: center; padding: 20px;",
                textOutput("bp_stat"))
          )
        ),
        card(
          card_header("Durbin-Watson Test p-value"),
          card_body(
            div(style = "font-size: 2rem; font-weight: bold; text-align: center; padding: 20px;",
                textOutput("dw_p"))
          )
        )
      ),
      card(
        card_header("Fitted Linear Model Summary"),
        card_body(
          verbatimTextOutput("model_summary")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  fit_model <- reactive({
    req(input$predictor)
    formula_str <- paste0("mpg ~ ", input$predictor)
    lm(as.formula(formula_str), data = mtcars)
  })
  
  bp_result <- reactive({
    model <- fit_model()
    # WARNING: UNVERIFIED CALL for lmtest::bptest used with fitted lm object as formula
    lmtest::bptest(model, studentize = TRUE)
  })
  
  dw_result <- reactive({
    model <- fit_model()
    req(input$alternative)
    # WARNING: UNVERIFIED CALL for lmtest::dwtest used with fitted lm object as formula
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
    summary(fit_model())
  })
}

shinyApp(ui = ui, server = server)