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
    helpText("Select the direction of Granger causality using the ChickEgg dataset and the lag order for the auxiliary regression.")
  ),
  layout_columns(
    col_widths = 12,
    card(
      card_header("Granger Causality Test Results"),
      card_body(
        layout_column_wrap(
          width = "250px",
          value_box(
            title = "F Statistic",
            value = textOutput("f_stat"),
            showcase = bsicons::bs_icon("graph-up"),
            theme = "primary"
          ),
          value_box(
            title = "P-Value",
            value = textOutput("p_value"),
            showcase = bsicons::bs_icon("check2-circle"),
            theme = "success"
          )
        ),
        hr(),
        h4("Detailed ANOVA Table"),
        verbatimTextOutput("granger_summary")
      )
    )
  )
)

server <- function(input, output, session) {
  
  granger_result <- reactive({
    req(input$cause, input$order)
    data(ChickEgg, package = "lmtest")
    
    formula_spec <- if (input$cause == "chicken") {
      egg ~ chicken
    } else {
      chicken ~ egg
    }
    
    tryCatch({
      lmtest::grangertest(formula_spec, order = as.integer(input$order), data = ChickEgg)
    }, error = function(e) {
      NULL
    })
  })
  
  output$f_stat <- renderText({
    res <- granger_result()
    validate(need(!is.null(res), "Calculation failed"))
    f_val <- res$`F`[2]
    validate(need(!is.na(f_val), "F statistic unavailable"))
    sprintf("%.4f", f_val)
  })
  
  output$p_value <- renderText({
    res <- granger_result()
    validate(need(!is.null(res), "Calculation failed"))
    p_val <- res$`Pr(>F)`[2]
    validate(need(!is.na(p_val), "P-value unavailable"))
    sprintf("%.4f", p_val)
  })
  
  output$granger_summary <- renderPrint({
    res <- granger_result()
    validate(need(!is.null(res), "Unable to compute Granger causality test with current parameters."))
    print(res)
  })
}

shinyApp(ui, server)