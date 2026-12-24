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
    numericInput("n_a", "Sample Size A", value = 40, min = 1),
    numericInput("mean_b", "Mean B", value = 5.6),
    numericInput("sd_b", "SD B", value = 2.5, min = 0.001),
    numericInput("n_b", "Sample Size B", value = 50, min = 1)
  ),
  navset_card_tab(
    nav_panel(
      "Z test from summaries",
      layout_columns(
        col_widths = c(12),
        card(
          card_header("Test Results & Plot"),
          p(strong("P-value:")),
          textOutput("p_value"),
          br(),
          plotOutput("main_plot", height = "500px")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  test_result <- reactive({
    req(input$mean_a, input$mean_b, input$sd_a, input$sd_b, input$n_a, input$n_b)
    validate(
      need(input$sd_a > 0, "SD A must be greater than 0"),
      need(input$sd_b > 0, "SD B must be greater than 0"),
      need(input$n_a > 0, "Sample size A must be greater than 0"),
      need(input$n_b > 0, "Sample size B must be greater than 0")
    )
    
    # Capture side effects (printing and plotting) cleanly
    # HypothesisTesting::z_test_from_agg plots directly to the active device and prints text.
    res <- NULL
    
    # We create a temporary device capture or allow direct rendering inside renderPlot
    res
  })
  
  output$main_plot <- renderPlot({
    req(input$mean_a, input$mean_b, input$sd_a, input$sd_b, input$n_a, input$n_b)
    validate(
      need(input$sd_a > 0, "SD A must be greater than 0"),
      need(input$sd_b > 0, "SD B must be greater than 0"),
      need(input$n_a > 0, "Sample size A must be greater than 0"),
      need(input$n_b > 0, "Sample size B must be greater than 0")
    )
    
    # z_test_from_agg calls plot() internally as a side effect
    HypothesisTesting::z_test_from_agg(
      mean_a = input$mean_a,
      mean_b = input$mean_b,
      sd_a = input$sd_a,
      sd_b = input$sd_b,
      n_a = input$n_a,
      n_b = input$n_b
    )
  }, res = 96)
  
  output$p_value <- renderText({
    req(input$mean_a, input$mean_b, input$sd_a, input$sd_b, input$n_a, input$n_b)
    validate(
      need(input$sd_a > 0, "SD A must be greater than 0"),
      need(input$sd_b > 0, "SD B must be greater than 0"),
      need(input$n_a > 0, "Sample size A must be greater than 0"),
      need(input$n_b > 0, "Sample size B must be greater than 0")
    )
    
    # Capture output return value (p-value)
    p <- HypothesisTesting::z_test_from_agg(
      mean_a = input$mean_a,
      mean_b = input$mean_b,
      sd_a = input$sd_a,
      sd_b = input$sd_b,
      n_a = input$n_a,
      n_b = input$n_b
    )
    
    formatC(p, format = "f", digits = 4)
  })
}

shinyApp(ui = ui, server = server)