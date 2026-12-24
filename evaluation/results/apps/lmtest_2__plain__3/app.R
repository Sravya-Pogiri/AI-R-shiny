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
        col_widths = c(6, 6),
        card(
          card_header("F statistic"),
          card_body(textOutput("f_stat"))
        ),
        card(
          card_header("P value"),
          card_body(textOutput("p_value"))
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  gt_result <- reactive({
    cause_var <- input$cause
    effect_var <- if (cause_var == "chicken") "egg" else "chicken"
    
    # ChickEgg is a multivariate time series (ts)
    # lmtest::grangertest accepts formula or ts objects
    formula_obj <- as.formula(paste(effect_var, "~", cause_var))
    
    res <- grangertest(formula_obj, order = input$order, data = ChickEgg)
    
    # grangertest returns ananova table
    # F stat is in the second row, 'F' column
    # p-value is in the second row, 'Pr(>F)' column
    list(
      f = res$F[2],
      p = res$`Pr(>F)`[2]
    )
  })
  
  output$f_stat <- renderText({
    res <- gt_result()
    if (is.na(res$f)) {
      return("NA")
    }
    round(res$f, 4)
  })
  
  output$p_value <- renderText({
    res <- gt_result()
    if (is.na(res$p)) {
      return("NA")
    }
    round(res$p, 4)
  })
}

shinyApp(ui = ui, server = server)