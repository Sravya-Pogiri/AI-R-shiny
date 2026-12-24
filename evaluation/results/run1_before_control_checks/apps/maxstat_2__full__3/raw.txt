library(shiny)
library(bslib)
library(maxstat)

ui <- page_sidebar(
  title = "Approximate p-values and quantiles (Lausen & Schumacher, 1992)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Parameters",
    numericInput("b", "Quantile (b):", value = 3, min = 0, step = 0.1),
    numericInput("p", "Probability (p):", value = 0.05, min = 0.0001, max = 1, step = 0.01),
    numericInput("minprop", "Min Proportion (minprop):", value = 0.1, min = 0.01, max = 0.49, step = 0.05),
    numericInput("maxprop", "Max Proportion (maxprop):", value = 0.9, min = 0.51, max = 0.99, step = 0.05),
    helpText("Calculations are performed automatically using the maxstat package.")
  ),
  layout_columns(
    col_widths = c(6, 6),
    card(
      card_header("Approximate p-value"),
      card_body(
        p("Probability that a maximally selected statistic >= b is observed:"),
        tags$h3(textOutput("p_value", inline = TRUE))
      )
    ),
    card(
      card_header("Approximate Quantile"),
      card_body(
        p("Quantile corresponding to probability p:"),
        tags$h3(textOutput("quantile", inline = TRUE))
      )
    )
  )
)

server <- function(input, output, session) {
  
  calc_p_value <- reactive({
    req(input$b, input$minprop, input$maxprop)
    validate(
      need(input$minprop < input$maxprop, "Min proportion must be less than max proportion.")
    )
    val <- maxstat::pLausen92(b = input$b, minprop = input$minprop, maxprop = input$maxprop)
    round(val, 4)
  })
  
  calc_quantile <- reactive({
    req(input$p, input$minprop, input$maxprop)
    validate(
      need(input$minprop < input$maxprop, "Min proportion must be less than max proportion."),
      need(input$p > 0 && input$p < 1, "Probability p must be between 0 and 1.")
    )
    val <- maxstat::qLausen92(p = input$p, minprop = input$minprop, maxprop = input$maxprop)
    round(val, 4)
  })
  
  output$p_value <- renderText({
    calc_p_value()
  })
  
  output$quantile <- renderText({
    calc_quantile()
  })
}

shinyApp(ui, server)