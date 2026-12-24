library(shiny)
library(bslib)
library(lmtest)

ui <- page_sidebar(
  title = "Regression Diagnostics (mtcars)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Model Settings",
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
      )
    )
  )
)

server <- function(input, output, session) {
  
  model_fit <- reactive({
    req(input$predictor)
    formula_str <- paste0("mpg ~ ", input$predictor)
    lm(as.formula(formula_str), data = mtcars)
  })
  
  bp_result <- reactive({
    req(model_fit())
    lmtest::bptest(model_fit(), studentize = TRUE)
  })
  
  dw_result <- reactive({
    req(model_fit(), input$alternative)
    lmtest::dwtest(model_fit(), alternative = input$alternative)
  })
  
  output$bp_stat <- renderText({
    req(bp_result())
    stat_val <- bp_result()$statistic
    round(as.numeric(stat_val), 4)
  })
  
  output$dw_p <- renderText({
    req(dw_result())
    pval <- dw_result()$p.value
    round(as.numeric(pval), 4)
  })
}

shinyApp(ui, server)