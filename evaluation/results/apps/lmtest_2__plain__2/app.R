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
    
    # ChickEgg is a multivariate time series (ts) object with columns "chicken" and "egg"
    if (input$cause == "chicken") {
      # Test if chicken Granger-causes egg: egg ~ chicken
      res <- grangertest(egg ~ chicken, order = input$order, data = ChickEgg)
    } else {
      # Test if egg Granger-causes chicken: chicken ~ egg
      res <- grangertest(chicken ~ egg, order = input$order, data = ChickEgg)
    }
    
    list(
      f = res$F[2],
      p = res$`Pr(>F)`[2]
    )
  })
  
  output$f_stat <- renderText({
    res <- gt_results()
    if (is.na(res$f)) return("NA")
    sprintf("%.4f", res$f)
  })
  
  output$p_value <- renderText({
    res <- gt_results()
    if (is.na(res$p)) return("NA")
    sprintf("%.4f", res$p)
  })
}

shinyApp(ui, server)