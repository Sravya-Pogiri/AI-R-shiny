library(shiny)
library(bslib)
library(HypothesisTesting)

ui <- page_sidebar(
  title = "Z Test from Summaries",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Group Parameters",
    numericInput("mean_a", "Mean A", value = 5),
    numericInput("sd_a", "SD A", value = 2),
    numericInput("n_a", "Sample Size A", value = 40),
    numericInput("mean_b", "Mean B", value = 5.6),
    numericInput("sd_b", "SD B", value = 2.5),
    numericInput("n_b", "Sample Size B", value = 50)
  ),
  layout_columns(
    col_widths = c(12),
    card(
      card_header("Z Test Results"),
      div(
        class = "p-3",
        tags$h5("P-Value:"),
        verbatimTextOutput("p_value", placeholder = TRUE)
      )
    ),
    card(
      card_header("Possibility Plot"),
      plotOutput("main_plot", height = "500px")
    )
  )
)

server <- function(input, output, session) {
  
  test_result <- reactive({
    req(input$mean_a, input$mean_b, input$sd_a, input$sd_b, input$n_a, input$n_b)
    validate(
      need(input$sd_a > 0, "SD A must be greater than 0"),
      need(input$sd_b > 0, "SD B must be greater than 0"),
      need(input$n_a > 0, "Sample Size A must be greater than 0"),
      need(input$n_b > 0, "Sample Size B must be greater than 0")
    )
    
    # Capture and suppress the print output from HypothesisTesting::z_test_from_agg
    p_val <- capture.output({
      res <- HypothesisTesting::z_test_from_agg(
        mean_a = input$mean_a,
        mean_b = input$mean_b,
        sd_a = input$sd_a,
        sd_b = input$sd_b,
        n_a = input$n_a,
        n_b = input$n_b
      )
    })
    
    res
  })
  
  output$p_value <- renderText({
    p <- test_result()
    sprintf("%.4f", p)
  })
  
  output$main_plot <- renderPlot({
    req(input$mean_a, input$mean_b, input$sd_a, input$sd_b, input$n_a, input$n_b)
    validate(
      need(input$sd_a > 0, "SD A must be greater than 0"),
      need(input$sd_b > 0, "SD B must be greater than 0"),
      need(input$n_a > 0, "Sample Size A must be greater than 0"),
      need(input$n_b > 0, "Sample Size B must be greater than 0")
    )
    
    # The function z_test_from_agg plots directly as a side effect.
    # We call it inside renderPlot so its base-R plot is captured.
    invisible(capture.output({
      HypothesisTesting::z_test_from_agg(
        mean_a = input$mean_a,
        mean_b = input$mean_b,
        sd_a = input$sd_a,
        sd_b = input$sd_b,
        n_a = input$n_a,
        n_b = input$n_b
      )
    }))
  }, res = 96)
  
}

shinyApp(ui, server)