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
    numericInput("n_a", "Sample Size A", value = 40, min = 1, step = 1),
    numericInput("mean_b", "Mean B", value = 5.6),
    numericInput("sd_b", "SD B", value = 2.5),
    numericInput("n_b", "Sample Size B", value = 50, min = 1, step = 1)
  ),
  layout_columns(
    col_widths = c(12),
    card(
      card_header("Z Test Results & Plot"),
      layout_columns(
        col_widths = c(12),
        div(
          tags$strong("P-Value: "),
          textOutput("p_value", inline = TRUE)
        )
      ),
      plotOutput("main_plot", height = "450px")
    )
  )
)

server <- function(input, output, session) {
  
  test_result <- reactive({
    req(input$mean_a, input$sd_a, input$n_a, input$mean_b, input$sd_b, input$n_b)
    validate(
      need(input$sd_a > 0, "SD A must be greater than 0"),
      need(input$sd_b > 0, "SD B must be greater than 0"),
      need(input$n_a > 0, "Sample size A must be greater than 0"),
      need(input$n_b > 0, "Sample size B must be greater than 0")
    )
    
    # HypothesisTesting::z_test_from_agg prints to console and opens a base plot device.
    # We capture the returned p-value.
    p_val <- HypothesisTesting::z_test_from_agg(
      mean_a = input$mean_a,
      mean_b = input$mean_b,
      sd_a = input$sd_a,
      sd_b = input$sd_b,
      n_a = input$n_a,
      n_b = input$n_b
    )
    p_val
  })
  
  output$p_value <- renderText({
    res <- test_result()
    req(res)
    round(as.numeric(res), 4)
  })
  
  output$main_plot <- renderPlot({
    req(input$mean_a, input$sd_a, input$n_a, input$mean_b, input$sd_b, input$n_b)
    validate(
      need(input$sd_a > 0, ""),
      need(input$sd_b > 0, ""),
      need(input$n_a > 0, ""),
      need(input$n_b > 0, "")
    )
    
    # Re-run or execute the plotting side-effect inside renderPlot 
    # so that Shiny manages the graphical device properly.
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