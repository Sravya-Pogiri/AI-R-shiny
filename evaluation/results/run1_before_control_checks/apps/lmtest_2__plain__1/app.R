library(shiny)
library(bslib)
library(lmtest)

data("ChickEgg", package = "lmtest")

ui <- page_sidebar(
  title = "Granger Causality",
  sidebar = sidebar(
    selectInput("cause", "Cause series", choices = c("chicken", "egg"), selected = "chicken"),
    numericInput("order", "Lag order", value = 3, min = 1, step = 1)
  ),
  navset_card_tab(
    nav_panel(
      "Granger causality",
      layout_columns(
        card(
          card_header("F statistic"),
          textOutput("f_stat")
        ),
        card(
          card_header("P-value"),
          textOutput("p_value")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  gt_result <- reactive({
    req(input$cause, input$order)
    
    # ChickEgg is a multivariate time series (zoo/ts object) with columns 'chicken' and 'egg'
    # grangertest(formula, order, data)
    # To test if x causes y: grangertest(y ~ x, order = lag, data = data)
    
    if (input$cause == "chicken") {
      # chicken causes egg
      res <- grangertest(egg ~ chicken, order = input$order, data = ChickEgg)
    } else {
      # egg causes chicken
      res <- grangertest(chicken ~ egg, order = input$order, data = ChickEgg)
    }
    
    # Extract F statistic and p-value from the second row of the ANOVA-like table
    f_val <- res$F[2]
    p_val <- res$`Pr(>F)`[2]
    
    list(f = f_val, p = p_val)
  })
  
  output$f_stat <- renderText({
    res <- gt_result()
    if (is.na(res$f)) return("NA")
    sprintf("%.4f", res$f)
  })
  
  output$p_value <- renderText({
    res <- gt_result()
    if (is.na(res$p)) return("NA")
    sprintf("%.4f", res$p)
  })
}

shinyApp(ui, server)