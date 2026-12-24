library(shiny)
library(bslib)
library(maxstat)

ui <- page_fluid(
  theme = bs_theme(version = 5),
  title = "Lausen and Schumacher (1992) Approximation",
  
  card(
    card_header("Approximate p-values and quantiles"),
    card_body(
      layout_columns(
        numericInput("b", "b", value = 3),
        numericInput("p", "p", value = 0.05),
        numericInput("minprop", "minprop", value = 0.1),
        numericInput("maxprop", "maxprop", value = 0.9)
      ),
      layout_columns(
        div(
          tags$b("p-value:"),
          textOutput("p_value", inline = TRUE)
        ),
        div(
          tags$b("Quantile:"),
          textOutput("quantile", inline = TRUE)
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  calc_p <- reactive({
    req(input$b, input$minprop, input$maxprop)
    val <- tryCatch({
      pLausen92(b = input$b, minprop = input$minprop, maxprop = input$maxprop)
    }, error = function(e) NA)
    round(val, 4)
  })
  
  calc_q <- reactive({
    req(input$p, input$minprop, input$maxprop)
    val <- tryCatch({
      qLausen92(p = input$p, minprop = input$minprop, maxprop = input$maxprop)
    }, error = function(e) NA)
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