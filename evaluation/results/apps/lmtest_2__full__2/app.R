library(shiny)
library(bslib)
library(lmtest)

ui <- page_sidebar(
  title = "Granger Causality Analysis",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Test Parameters",
    selectInput("cause", "Cause Series", choices = c("chicken", "egg"), selected = "chicken"),
    numericInput("order", "Lag Order", value = 3, min = 1, max = 10, step = 1),
    helpText("Select the candidate causal series and lag order to test Granger causality using the ChickEgg dataset.")
  ),
  layout_columns(
    col_widths = c(6, 6),
    card(
      card_header("F-Statistic"),
      card_body(
        class = "text-center fs-3",
        textOutput("f_stat", container = span)
      )
    ),
    card(
      card_header("p-Value"),
      card_body(
        class = "text-center fs-3",
        textOutput("p_value", container = span)
      )
    )
  ),
  card(
    card_header("Dataset Preview & Details"),
    card_body(
      p("Using the ChickEgg dataset from the lmtest package."),
      DT::dataTableOutput("chick_egg_table")
    )
  )
)

server <- function(input, output, session) {
  
  data("ChickEgg", package = "lmtest")
  
  granger_result <- reactive({
    req(input$cause, input$order)
    
    formula_spec <- if (input$cause == "chicken") {
      as.formula("egg ~ chicken")
    } else {
      as.formula("chicken ~ egg")
    }
    
    tryCatch({
      lmtest::grangertest(formula_spec, order = input$order, data = ChickEgg)
    }, error = function(e) {
      NULL
    })
  })
  
  output$f_stat <- renderText({
    res <- granger_result()
    req(!is.null(res))
    f_val <- res$`F`[2]
    req(!is.na(f_val))
    formatC(f_val, digits = 4, format = "f")
  })
  
  output$p_value <- renderText({
    res <- granger_result()
    req(!is.null(res))
    p_val <- res$`Pr(>F)`[2]
    req(!is.na(p_val))
    formatC(p_val, digits = 4, format = "f")
  })
  
  output$chick_egg_table <- DT::renderDataTable({
    DT::datatable(
      as.data.frame(ChickEgg),
      options = list(pageLength = 10, scrollX = TRUE),
      rownames = TRUE
    )
  })
}

shinyApp(ui, server)