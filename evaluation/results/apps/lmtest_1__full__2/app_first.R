library(shiny)
library(bslib)
library(lmtest)

ui <- page_sidebar(
  title = "Regression Diagnostics (mtcars)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Model Settings",
    selectInput("predictor", "Predictor Variable", choices = c("hp", "wt", "disp"), selected = "hp"),
    selectInput("alternative", "DW Alternative Hypothesis", choices = c("greater", "two.sided", "less"), selected = "greater")
  ),
  navset_card_tab(
    nav_panel(
      "Regression diagnostics",
      layout_columns(
        col_widths = c(6, 6),
        card(
          card_header("Studentized Breusch-Pagan Test Statistic"),
          card_body(
            h3(textOutput("bp_stat"), class = "text-primary text-center")
          )
        ),
        card(
          card_header("Durbin-Watson Test p-value"),
          card_body(
            h3(textOutput("dw_p"), class = "text-primary text-center")
          )
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  fit_model <- reactive({
    req(input$predictor)
    formula_str <- paste("mpg ~", input$predictor)
    lm(as.formula(formula_str), data = mtcars)
  })
  
  bp_result <- reactive({
    model <- fit_model()
    lmtest::bptest(model)
  })
  
  dw_result <- reactive({
    model <- fit_model()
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
}

shinyApp(ui = ui, server = server)