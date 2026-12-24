library(shiny)
library(bslib)
library(maxstat)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "flatly"),
  titlePanel("Approximate p-values and quantiles"),
  sidebarLayout(
    sidebarPanel(
      numericInput("b", "Observed statistic b:", value = 3, step = 0.1),
      numericInput("p", "Upper-tail probability p:", value = 0.05, min = 0, max = 1, step = 0.01),
      numericInput("minprop", "Minimum proportion:", value = 0.1, min = 0, max = 0.5, step = 0.05),
      numericInput("maxprop", "Maximum proportion:", value = 0.9, min = 0.5, max = 1, step = 0.05)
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
            title = "Approximate quantile",
            value = textOutput("quantile"),
            theme = "success"
          )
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
    }, error = function(e) {
      NA
    })
    return(val)
  })
  
  calc_quantile <- reactive({
    req(input$p, input$minprop, input$maxprop)
    val <- tryCatch({
      qLausen92(p = input$p, minprop = input$minprop, maxprop = input$maxprop)
    }, error = function(e) {
      NA
    })
    return(val)
  })
  
  output$p_value <- renderText({
    p_val <- calc_p_value()
    if (is.na(p_val)) {
      return("N/A")
    }
    format(round(p_val, 4), nsmall = 4)
  })
  
  output$quantile <- renderText({
    q_val <- calc_quantile()
    if (is.na(q_val)) {
      return("N/A")
    }
    format(round(q_val, 4), nsmall = 4)
  })
}

shinyApp(ui = ui, server = server)