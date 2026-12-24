library(shiny)
library(bslib)
library(maxstat)

ui <- page_sidebar(
  title = "Approximate p-values and quantiles (Lausen & Schumacher, 1992)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Parameters",
    width = 320,
    numericInput("b", "Quantile (b):", value = 3, step = 0.1),
    numericInput("p", "Probability (p):", value = 0.05, min = 0.001, max = 0.999, step = 0.01),
    numericInput("minprop", "Minimum proportion (minprop):", value = 0.1, min = 0.01, max = 0.49, step = 0.05),
    numericInput("maxprop", "Maximum proportion (maxprop):", value = 0.9, min = 0.51, max = 0.99, step = 0.05),
    helpText("Calculations based on Lausen and Schumacher (1992) approximation for maximally selected rank statistics.")
  ),
  layout_columns(
    col_widths = c(6, 6),
    card(
      card_header("Approximate p-value"),
      card_body(
        p("Probability that a maximally selected statistic >= b is observed under independence:"),
        div(style = "font-size: 2rem; font-weight: bold; color: #0054AD; text-align: center; margin-top: 20px;",
            textOutput("p_value", inline = TRUE))
      )
    ),
    card(
      card_header("Quantile"),
      card_body(
        p("Quantile of the statistic for the chosen upper-tail probability p:"),
        div(style = "font-size: 2rem; font-weight: bold; color: #0054AD; text-align: center; margin-top: 20px;",
            textOutput("quantile", inline = TRUE))
      )
    )
  )
)

server <- function(input, output, session) {
  
  calc_p <- reactive({
    req(input$b, input$minprop, input$maxprop)
    validate(
      need(input$minprop > 0 && input$minprop < input$maxprop && input$maxprop < 1, 
           "Ensure 0 < minprop < maxprop < 1.")
    )
    val <- maxstat::pLausen92(b = input$b, minprop = input$minprop, maxprop = input$maxprop)
    round(val, 4)
  })
  
  calc_q <- reactive({
    req(input$p, input$minprop, input$maxprop)
    validate(
      need(input$p > 0 && input$p < 1, "Probability p must be between 0 and 1."),
      need(input$minprop > 0 && input$minprop < input$maxprop && input$maxprop < 1, 
           "Ensure 0 < minprop < maxprop < 1.")
    )
    val <- maxstat::qLausen92(p = input$p, minprop = input$minprop, maxprop = input$maxprop)
    round(val, 4)
  })
  
  output$p_value <- renderText({
    calc_p()
  })
  
  output$quantile <- renderText({
    calc_q()
  })
}

shinyApp(ui = ui, server = server)