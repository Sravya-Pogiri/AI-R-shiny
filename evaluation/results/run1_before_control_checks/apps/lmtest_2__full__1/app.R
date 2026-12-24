library(shiny)
library(bslib)
library(lmtest)

data(ChickEgg, package = "lmtest")

ui <- page_sidebar(
  title = "Granger Causality Analysis",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Model Parameters",
    selectInput("cause", "Cause Series", choices = c("chicken", "egg"), selected = "chicken"),
    numericInput("order", "Lag Order", value = 3, min = 1, max = 10, step = 1),
    helpText("Select the candidate causal series and the number of lags for the auxiliary regression.")
  ),
  layout_columns(
    col_widths = c(12),
    card(
      card_header("Granger Causality Test Results"),
      card_body(
        layout_column_wrap(
          width = "250px",
          value_box(
            title = "F Statistic",
            value = textOutput("f_stat", inline = TRUE),
            showcase = bsicons::bs_icon("graph-up"),
            theme = "primary"
          ),
          value_box(
            title = "P-Value",
            value = textOutput("p_value", inline = TRUE),
            showcase = bsicons::bs_icon("calculator"),
            theme = "info"
          )
        ),
        hr(),
        h4("Detailed ANOVA Table"),
        verbatimTextOutput("anova_summary")
      )
    )
  )
)

server <- function(input, output, session) {
  
  granger_result <- reactive({
    req(input$cause, input$order)
    
    formula_str <- if (input$cause == "chicken") {
      egg ~ chicken
    } else {
      chicken ~ egg
    }
    
    tryCatch({
      lmtest::grangertest(formula_str, order = input$order, data = ChickEgg)
    }, error = function(e) {
      NULL
    })
  })
  
  output$f_stat <- renderText({
    res <- granger_result()
    req(res)
    f_val <- res$`F`[2]
    if (is.null(f_val) || is.na(f_val)) return("N/A")
    format(round(f_val, 4), nsmall = 4)
  })
  
  output$p_value <- renderText({
    res <- granger_result()
    req(res)
    p_val <- res$`Pr(>F)`[2]
    if (is.null(p_val) || is.na(p_val)) return("N/A")
    if (p_val < 0.0001) {
      "< 0.0001"
    } else {
      format(round(p_val, 4), nsmall = 4)
    }
  })
  
  output$anova_summary <- renderPrint({
    res <- granger_result()
    req(res)
    print(res)
  })
}

shinyApp(ui = ui, server = server)