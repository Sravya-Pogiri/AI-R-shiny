library(shiny)
library(bslib)
library(maxstat)

ui <- page_sidebar(
  title = "Approximate p-values and quantiles (Lausen & Schumacher, 1992)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Parameters",
    numericInput("b", "Quantile (b):", value = 3, step = 0.1),
    numericInput("p", "Probability (p):", value = 0.05, min = 0.001, max = 0.999, step = 0.01),
    numericInput("minprop", "Minimum proportion (minprop):", value = 0.1, min = 0.01, max = 0.49, step = 0.05),
    numericInput("maxprop", "Maximum proportion (maxprop):", value = 0.9, min = 0.51, max = 0.99, step = 0.05),
    helpText("Calculations are performed automatically using maxstat::pLausen92 and maxstat::qLausen92.")
  ),
  layout_columns(
    col_widths = c(6, 6),
    card(
      card_header("Approximate p-value"),
      card_body(
        p("Probability that a maximally selected statistic >= b is observed under independence:"),
        tags$h3(textOutput("p_value"))
      )
    ),
    card(
      card_header("Approximate Quantile"),
      card_body(
        p("Quantile corresponding to the chosen upper-tail probability p:"),
        tags$h3(textOutput("quantile"))
      )
    )
  ),
  card(
    card_header("About Lausen & Schumacher (1992) Approximation"),
    card_body(
      p("This application utilizes the maximally selected rank statistics approximation methods proposed by Lausen and Schumacher (1992), implemented in the R package ", tags$code("maxstat"), "."),
      p("• ", tags$strong("p_value:"), " Computed via ", tags$code("maxstat::pLausen92(b, minprop, maxprop)")),
      p("• ", tags$strong("quantile:"), " Computed via ", tags$code("maxstat::qLausen92(p, minprop, maxprop)"))
    )
  )
)

server <- function(input, output, session) {
  
  # Reactive calculation for p-value given quantile b
  calc_p_value <- reactive({
    req(input$b, input$minprop, input$maxprop)
    validate(
      need(input$minprop < input$maxprop, "minprop must be less than maxprop"),
      need(input$minprop > 0 && input$minprop < 1, "minprop must be between 0 and 1"),
      need(input$maxprop > 0 && input$maxprop < 1, "maxprop must be between 0 and 1")
    )
    # WARNING: UNVERIFIED CALL wrapper if needed, but maxstat::pLausen92 is fully specified here
    res <- maxstat::pLausen92(b = input$b, minprop = input$minprop, maxprop = input$maxprop)
    return(res)
  })
  
  # Reactive calculation for quantile given probability p
  calc_quantile <- reactive({
    req(input$p, input$minprop, input$maxprop)
    validate(
      need(input$minprop < input$maxprop, "minprop must be less than maxprop"),
      need(input$p > 0 && input$p < 1, "Probability p must be between 0 and 1")
    )
    res <- maxstat::qLausen92(p = input$p, minprop = input$minprop, maxprop = input$maxprop)
    return(res)
  })
  
  output$p_value <- renderText({
    val <- calc_p_value()
    format(round(val, 4), nsmall = 4)
  })
  
  output$quantile <- renderText({
    val <- calc_quantile()
    format(round(val, 4), nsmall = 4)
  })
  
}

shinyApp(ui = ui, server = server)