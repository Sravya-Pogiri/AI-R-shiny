library(shiny)
library(bslib)
library(maxstat)

ui <- page_sidebar(
  title = "Maximally Selected Rank Statistics (Lausen & Schumacher, 1992)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Parameters",
    width = 320,
    numericInput("b", "Quantile (b):", value = 3, min = 0, step = 0.1),
    numericInput("p", "Probability (p):", value = 0.05, min = 0.001, max = 0.999, step = 0.01),
    numericInput("minprop", "Minimum Proportion (minprop):", value = 0.1, min = 0.01, max = 0.49, step = 0.05),
    numericInput("maxprop", "Maximum Proportion (maxprop):", value = 0.9, min = 0.51, max = 0.99, step = 0.05),
    helpText("Adjust parameters above to instantly update approximate p-values and quantiles based on Lausen and Schumacher (1992).")
  ),
  navset_card_tab(
    nav_panel(
      "Approximate p-values and quantiles",
      layout_columns(
        col_widths = c(6, 6),
        card(
          card_header("Approximate p-value"),
          card_body(
            p("Probability that a maximally selected statistic >= b is observed under independence:"),
            div(style = "font-size: 2rem; font-weight: bold; color: #0054AD; text-align: center; margin-top: 20px;",
                textOutput("p_value"))
          )
        ),
        card(
          card_header("Quantile of Statistic"),
          card_body(
            p("Quantile corresponding to the chosen upper-tail probability p:"),
            div(style = "font-size: 2rem; font-weight: bold; color: #28a745; text-align: center; margin-top: 20px;",
                textOutput("quantile"))
          )
        )
      ),
      card(
        card_header("Methodology Overview"),
        card_body(
          tags$ul(
            tags$li("Approximations follow Lausen and Schumacher (1992) for maximally selected rank statistics."),
            tags$li(strong("pLausen92"), " computes the approximate p-value for a given test statistic quantile b."),
            tags$li(strong("qLausen92"), " computes the quantile corresponding to a given significance level p using numerical optimization over the pLausen92 approximation."),
            tags$li("Constraints minprop and maxprop restrict the search region for the cutpoint proportions.")
          )
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  # Reactive calculation for p-value using pLausen92
  calc_p_value <- reactive({
    req(input$b, input$minprop, input$maxprop)
    validate(
      need(input$minprop < input$maxprop, "minprop must be strictly less than maxprop.")
    )
    tryCatch({
      maxstat::pLausen92(b = input$b, minprop = input$minprop, maxprop = input$maxprop)
    }, error = function(e) {
      NA
    })
  })
  
  # Reactive calculation for quantile using qLausen92
  calc_quantile <- reactive({
    req(input$p, input$minprop, input$maxprop)
    validate(
      need(input$minprop < input$maxprop, "minprop must be strictly less than maxprop."),
      need(input$p > 0 && input$p < 1, "Probability p must be between 0 and 1.")
    )
    tryCatch({
      maxstat::qLausen92(p = input$p, minprop = input$minprop, maxprop = input$maxprop)
    }, error = function(e) {
      NA
    })
  })
  
  # Render p_value output (raw number, rounded to 4 decimal places)
  output$p_value <- renderText({
    val <- calc_p_value()
    if (is.na(val)) "Error" else sprintf("%.4f", val)
  })
  
  # Render quantile output (raw number, rounded to 4 decimal places)
  output$quantile <- renderText({
    val <- calc_quantile()
    if (is.na(val)) "Error" else sprintf("%.4f", val)
  })
  
}

shinyApp(ui = ui, server = server)