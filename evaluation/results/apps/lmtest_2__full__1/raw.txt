library(shiny)
library(bslib)
library(lmtest)

ui <- page_sidebar(
  title = "Granger Causality Analysis",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Model Parameters",
    selectInput("cause", "Cause Series", choices = c("chicken", "egg"), selected = "chicken"),
    numericInput("order", "Lag Order", value = 3, min = 1, max = 10, step = 1),
    helpText("Select the directional relationship and the number of lags to include in the auxiliary regression using the lmtest ChickEgg dataset.")
  ),
  card(
    card_header("Granger Test Results"),
    layout_column_wrap(
      width = "1/2",
      value_box(
        title = "F Statistic",
        value = textOutput("f_stat"),
        showcase = bsicons::bs_icon("graph-up"),
        theme = "primary"
      ),
      value_box(
        title = "p-Value",
        value = textOutput("p_value"),
        showcase = bsicons::bs_icon("check2-circle"),
        theme = "success"
      )
    ),
    card_footer("Test results generated via lmtest::grangertest")
  )
)

server <- function(input, output, session) {
  
  data(ChickEgg, package = "lmtest")
  
  test_result <- reactive({
    req(input$cause, input$order)
    
    formula_spec <- if (input$cause == "chicken") {
      egg ~ chicken
    } else {
      chicken ~ egg
    }
    
    res <- lmtest::grangertest(formula_spec, order = input$order, data = ChickEgg)
    res
  })
  
  output$f_stat <- renderText({
    res <- test_result()
    f_val <- res$F[2]
    req(!is.na(f_val))
    formatC(f_val, format = "f", digits = 4)
  })
  
  output$p_value <- renderText({
    res <- test_result()
    p_val <- res$`Pr(>F)`[2]
    req(!is.na(p_val))
    formatC(p_val, format = "f", digits = 4)
  })
  
}

shinyApp(ui = ui, server = server)