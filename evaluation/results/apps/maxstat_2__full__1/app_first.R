library(shiny)
library(bslib)
library(maxstat)

ui <- page_sidebar(
  title = "Approximate p-values and quantiles (Lausen & Schumacher 1992)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Parameters",
    numericInput("b", "Quantile (b):", value = 3, step = 0.1),
    numericInput("p", "Probability (p):", value = 0.05, min = 0.001, max = 0.999, step = 0.01),
    numericInput("minprop", "Minimum proportion (minprop):", value = 0.1, min = 0.01, max = 0.49, step = 0.05),
    numericInput("maxprop", "Maximum proportion (maxprop):", value = 0.9, min = 0.51, max = 0.99, step = 0.05)
  ),
  navset_card_tab(
    nav_panel(
      "Approximate p-values and quantiles",
      layout_columns(
        col_widths = c(6, 6),
        card(
          card_header("Approximate p-value (pLausen92)"),
          card_body(
            p("The probability that, under the hypothesis of independence, a maximally selected statistic greater equal b is observed:"),
            tags$h3(textOutput("p_value", container = span))
          )
        ),
        card(
          card_header("Approximate quantile (qLausen92)"),
          card_body(
            p("The quantile of the statistic for the chosen upper-tail probability p:"),
            tags$h3(textOutput("quantile", container = span))
          )
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  calc_p <- reactive({
    req(input$b, input$minprop, input$maxprop)
    validate(
      need(input$minprop < input$maxprop, "minprop must be less than maxprop")
    )
    maxstat::pLausen92(b = input$b, minprop = input$minprop, maxprop = input$maxprop)
  })
  
  calc_q <- reactive({
    req(input$p, input$minprop, input$maxprop)
    validate(
      need(input$minprop < input$maxprop, "minprop must be less than maxprop"),
      need(input$p > 0 && input$p < 1, "Probability p must be between 0 and 1")
    )
    maxstat::qLausen92(p = input$p, minprop = input$minprop, maxprop = input$maxprop)
  })
  
  output$p_value <- renderText({
    val <- calc_p()
    round(val, 4)
  })
  
  output$quantile <- renderText({
    val <- calc_q()
    round(val, 4)
  })
}

shinyApp(ui = ui, server = server)