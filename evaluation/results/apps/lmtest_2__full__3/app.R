library(shiny)
library(bslib)
library(lmtest)

data(ChickEgg, package = "lmtest")

ui <- page_sidebar(
  title = "Granger Causality Analysis",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Test Parameters",
    selectInput("cause", "Cause Series", choices = c("chicken", "egg"), selected = "chicken"),
    numericInput("order", "Lag Order", value = 3, min = 1, max = 10, step = 1),
    helpText("Select the direction of Granger causality and the number of lags to include in the auxiliary regression.")
  ),
  layout_columns(
    col_widths = c(6, 6),
    card(
      card_header("F Statistic"),
      card_body(
        div(style = "font-size: 36px; font-weight: bold; text-align: center; color: #0054AD;",
            textOutput("f_stat"))
      )
    ),
    card(
      card_header("p-Value"),
      card_body(
        div(style = "font-size: 36px; font-weight: bold; text-align: center; color: #0054AD;",
            textOutput("p_value"))
      )
    )
  ),
  card(
    card_header("Granger Test Summary"),
    card_body(
      verbatimTextOutput("granger_summary")
    )
  )
)

server <- function(input, output, session) {
  
  granger_result <- reactive({
    req(input$cause, input$order)
    
    formula_obj <- if (input$cause == "chicken") {
      egg ~ chicken
    } else {
      chicken ~ egg
    }
    
    tryCatch({
      lmtest::grangertest(formula_obj, order = input$order, data = ChickEgg)
    }, error = function(e) {
      NULL
    })
  })
  
  output$f_stat <- renderText({
    res <- granger_result()
    validate(need(!is.null(res), "Calculation error"))
    f_val <- res$`F`[2]
    validate(need(!is.na(f_val), "N/A"))
    format(round(f_val, 4), nsmall = 4)
  })
  
  output$p_value <- renderText({
    res <- granger_result()
    validate(need(!is.null(res), "Calculation error"))
    p_val <- res$`Pr(>F)`[2]
    validate(need(!is.na(p_val), "N/A"))
    format(round(p_val, 4), nsmall = 4)
  })
  
  output$granger_summary <- renderPrint({
    res <- granger_result()
    req(res)
    print(res)
  })
}

shinyApp(ui, server)