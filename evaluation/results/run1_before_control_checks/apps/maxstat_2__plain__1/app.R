library(shiny)
library(bslib)
library(maxstat)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "lumen"),
  title = "Lausen and Schumacher (1992) Approximation",
  
  card(
    card_header("Approximate p-values and quantiles"),
    card_body(
      layout_columns(
        numericInput("b", "Observed statistic b:", value = 3),
        numericInput("p", "Upper-tail probability p:", value = 0.05, min = 0, max = 1, step = 0.01),
        numericInput("minprop", "Minimum proportion (minprop):", value = 0.1, min = 0, max = 0.5, step = 0.05),
        numericInput("maxprop", "Maximum proportion (maxprop):", value = 0.9, min = 0.5, max = 1, step = 0.05)
      ),
      hr(),
      layout_columns(
        div(
          tags$b("Approximate p-value:"),
          textOutput("p_value", inline = TRUE)
        ),
        div(
          tags$b("Approximate quantile:"),
          textOutput("quantile", inline = TRUE)
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  calc_p_value <- reactive({
    req(input$b, input$minprop, input$maxprop)
    val <- tryCatch({
      pLausen92(b = input$b, minprop = input$minprop, maxprop = input$maxprop)
    }, error = function(e) { NA })
    round(val, 4)
  })
  
  calc_quantile <- reactive({
    req(input$p, input$minprop, input$maxprop)
    val <- tryCatch({
      qLausen92(p = input$p, minprop = input$minprop, maxprop = input$maxprop)
    }, error = function(e) { NA })
    round(val, 4)
  })
  
  output$p_value <- renderText({
    calc_p_value()
  })
  
  output$quantile <- renderText({
    calc_quantile()
  })
  
}

shinyApp(ui = ui, server = server)