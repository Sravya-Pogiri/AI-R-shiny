library(shiny)
library(bslib)
library(lmtest)

data(ChickEgg, package = "lmtest")

ui <- page_sidebar(
  title = "Granger causality",
  sidebar = sidebar(
    selectInput("cause", "Cause series", choices = c("chicken", "egg"), selected = "chicken"),
    numericInput("order", "Lag order", value = 3, min = 1, step = 1)
  ),
  navset_card_tab(
    nav_panel(
      "Granger causality",
      layout_columns(
        col_widths = c(6, 6),
        card(
          card_header("F statistic"),
          textOutput("f_stat")
        ),
        card(
          card_header("p-value"),
          textOutput("p_value")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  gt_results <- reactive({
    req(input$cause, input$order)
    
    # ChickEgg is a multivariate time series (ts) object
    # Columns are "chicken" and "egg"
    if (input$cause == "chicken") {
      # Does chicken cause egg? grangertest(y, x, order) tests if x causes y
      res <- grangertest(ChickEgg[, "egg"], ChickEgg[, "chicken"], order = input$order)
    } else {
      res <- grangertest(ChickEgg[, "chicken"], ChickEgg[, "egg"], order = input$order)
    }
    
    list(
      f = res$F[2],
      p = res$`Pr(>F)`[2]
    )
  })
  
  output$f_stat <- renderText({
    res <- gt_results()
    if (is.null(res$f) || is.na(res$f)) return("N/A")
    format(round(res$f, 4), nsmall = 4)
  })
  
  output$p_value <- renderText({
    res <- gt_results()
    if (is.null(res$p) || is.na(res$p)) return("N/A")
    format(round(res$p, 4), nsmall = 4)
  })
}

shinyApp(ui, server)