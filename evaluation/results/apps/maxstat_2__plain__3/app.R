library(shiny)
library(bslib)
library(maxstat)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "flatly"),
  titlePanel("Approximate p-values and quantiles"),
  sidebarLayout(
    sidebarPanel(
      numericInput("b", "Observed statistic (b):", value = 3),
      numericInput("p", "Upper-tail probability (p):", value = 0.05, min = 0, max = 1, step = 0.01),
      numericInput("minprop", "Minimum proportion (minprop):", value = 0.1, min = 0, max = 0.5, step = 0.05),
      numericInput("maxprop", "Maximum proportion (maxprop):", value = 0.9, min = 0.5, max = 1, step = 0.05)
    ),
    mainPanel(
      card(
        card_header("Lausen and Schumacher (1992) Approximations"),
        layout_column_wrap(
          width = 1/2,
          value_box(
            title = "Approximate p-value",
            value = textOutput("p_value"),
            theme = "primary"
          ),
          value_box(
            title = "Approximate Quantile",
            value = textOutput("quantile"),
            theme = "info"
          )
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  calc_p_value <- reactive({
    req(input$b, input$minprop, input$maxprop)
    tryCatch({
      res <- pLausen92(b = input$b, minprop = input$minprop, maxprop = input$maxprop)
      round(res, 4)
    }, error = function(e) {
      NA
    })
  })
  
  calc_quantile <- reactive({
    req(input$p, input$minprop, input$maxprop)
    tryCatch({
      res <- qLausen92(p = input$p, minprop = input$minprop, maxprop = input$maxprop)
      round(res, 4)
    }, error = function(e) {
      NA
    })
  })
  
  output$p_value <- renderText({
    calc_p_value()
  })
  
  output$quantile <- renderText({
    calc_quantile()
  })
}

shinyApp(ui = ui, server = server)