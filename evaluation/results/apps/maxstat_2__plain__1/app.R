library(shiny)
library(bslib)
library(maxstat)

ui <- page_fluid(
  theme = bs_theme(version = 5),
  titlePanel("Approximate p-values and quantiles (maxstat)"),
  sidebarLayout(
    sidebarPanel(
      numericInput("b", "b", value = 3),
      numericInput("p", "p", value = 0.05),
      numericInput("minprop", "minprop", value = 0.1),
      numericInput("maxprop", "maxprop", value = 0.9)
    ),
    mainPanel(
      navset_card_tab(
        nav_panel(
          "Approximate p-values and quantiles",
          layout_columns(
            card(
              card_header("Approximate p-value"),
              textOutput("p_value")
            ),
            card(
              card_header("Quantile"),
              textOutput("quantile")
            )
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
    val
  })
  
  calc_quantile <- reactive({
    req(input$p, input$minprop, input$maxprop)
    val <- tryCatch({
      qLausen92(p = input$p, minprop = input$minprop, maxprop = input$maxprop)
    }, error = function(e) {
      NA
    })
    val
  })
  
  output$p_value <- renderText({
    val <- calc_p_value()
    if (is.na(val)) return("NA")
    round(val, 4)
  })
  
  output$quantile <- renderText({
    val <- calc_quantile()
    if (is.na(val)) return("NA")
    round(val, 4)
  })
}

shinyApp(ui = ui, server = server)