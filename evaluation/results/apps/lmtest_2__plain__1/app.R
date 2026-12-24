library(shiny)
library(bslib)
library(lmtest)

data("ChickEgg", package = "lmtest")

ui <- page_sidebar(
  title = "Granger causality",
  sidebar = sidebar(
    selectInput("cause", "Cause series:", choices = c("chicken", "egg"), selected = "chicken"),
    numericInput("order", "Lag order:", value = 3, min = 1, step = 1)
  ),
  navset_card_tab(
    nav_panel(
      "Granger causality",
      layout_columns(
        col_widths = 6,
        card(
          card_header("F statistic"),
          card_body(
            textOutput("f_stat")
          )
        ),
        card(
          card_header("P-value"),
          card_body(
            textOutput("p_value")
          )
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  gt_results <- reactive({
    req(input$cause, input$order)
    
    # ChickEgg is a multivariate time series (zoo object) with columns "chicken" and "egg"
    if (input$cause == "chicken") {
      # Does chicken Granger-cause egg?
      # grangertest formula: y ~ x means does x Granger-cause y?
      # So egg ~ chicken tests if chicken causes egg.
      test <- grangertest(egg ~ chicken, order = input$order, data = ChickEgg)
    } else {
      # Does egg Granger-cause chicken?
      test <- grangertest(chicken ~ egg, order = input$order, data = ChickEgg)
    }
    
    list(
      f = test$F[2],
      p = test$`Pr(>F)`[2]
    )
  })
  
  output$f_stat <- renderText({
    res <- gt_results()
    if (is.na(res$f)) return("NA")
    round(res$f, 4)
  })
  
  output$p_value <- renderText({
    res <- gt_results()
    if (is.na(res$p)) return("NA")
    round(res$p, 4)
  })
}

shinyApp(ui = ui, server = server)