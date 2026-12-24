library(shiny)
library(bslib)
library(HypothesisTesting)

ui <- page_sidebar(
  title = "Z Test from Summaries",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Group Parameters",
    numericInput("mean_a", "Mean A", value = 5),
    numericInput("sd_a", "SD A", value = 2, min = 0.001),
    numericInput("n_a", "Sample Size A", value = 40, min = 1, step = 1),
    numericInput("mean_b", "Mean B", value = 5.6),
    numericInput("sd_b", "SD B", value = 2.5, min = 0.001),
    numericInput("n_b", "Sample Size B", value = 50, min = 1, step = 1)
  ),
  layout_columns(
    col_widths = c(12),
    card(
      card_header("Test Results & Plot"),
      div(
        class = "mb-3",
        tags$span("P-Value: ", style = "font-weight: bold;"),
        textOutput("p_value", inline = TRUE)
      ),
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
    
    # Capture side-effect plot and return p-value from HypothesisTesting::z_test_from_agg
    HypothesisTesting::z_test_from_agg(
      mean_a = input$mean_a,
      mean_b = input$mean_b,
      sd_a = input$sd_a,
      sd_b = input$sd_b,
      n_a = input$n_a,
      n_b = input$n_b
    )
  })
  
  output$p_value <- renderText({
    res <- test_result()
    format(round(res, 4), nsmall = 4)
  })
  
  output$main_plot <- renderPlot({
    # The function z_test_from_agg draws the plot as a side effect when called.
    # We call it inside renderPlot so the base graphics device captures it.
    req(input$mean_a, input$mean_b, input$sd_a, input$sd_b, input$n_a, input$n_b)
    
    op <- par(mar = c(5, 4, 4, 2) + 0.1)
    on.exit(par(op))
    
    HypothesisTesting::z_test_from_agg(
      mean_a = input$mean_a,
      mean_b = input$mean_b,
      sd_a = input$sd_a,
      sd_b = input$sd_b,
      n_a = input$n_a,
      n_b = input$n_b
    )
  }, res = 96)
}

shinyApp(ui = ui, server = server)