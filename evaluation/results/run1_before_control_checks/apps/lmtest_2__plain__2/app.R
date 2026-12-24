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
      title = "Granger causality",
      layout_columns(
        col_widths = c(6, 6),
        card(
          card_header("F statistic"),
          card_body(textOutput("f_stat"))
        ),
        card(
          card_header("p-value"),
          card_body(textOutput("p_value"))
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  gt_res <- reactive({
    req(input$cause, input$order)
    if (input$cause == "chicken") {
      res <- grangertest(egg ~ chicken, order = input$order, data = ChickEgg)
    } else {
      res <- grangertest(chicken ~ egg, order = input$order, data = ChickEgg)
    }
    res
  })
  
  output$f_stat <- renderText({
    res <- gt_res()
    f_val <- res$F[2]
    if (is.na(f_val)) return("NA")
    round(f_val, 4)
  })
  
  output$p_value <- renderText({
    res <- gt_res()
    p_val <- res$`Pr(>F)`[2]
    if (is.na(p_val)) return("NA")
    round(p_val, 4)
  })
}

shinyApp(ui, server)