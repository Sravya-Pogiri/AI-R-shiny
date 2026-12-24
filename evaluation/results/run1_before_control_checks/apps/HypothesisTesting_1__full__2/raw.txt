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
          card_header("Test Result"),
          div(
            class = "p-3",
            h4("Computed p-value:"),
            textOutput("p_value", container = span)
          )
        ),
        card(
          card_header("Distribution & Z-Value Plot"),
          full_screen = TRUE,
          plotOutput("main_plot", height = "450px")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  # Validate and execute the z_test_from_agg function reactively
  test_result <- reactive({
    req(input$mean_a, input$mean_b, input$sd_a, input$sd_b, input$n_a, input$n_b)
    validate(
      need(input$sd_a > 0, "SD A must be greater than 0"),
      need(input$sd_b > 0, "SD B must be greater than 0"),
      need(input$n_a > 0, "Sample size A must be greater than 0"),
      need(input$n_b > 0, "Sample size B must be greater than 0")
    )
    
    # Capture the return value (p-value) while allowing the package's side-effect plot 
    # to be drawn onto the active graphics device.
    p <- HypothesisTesting::z_test_from_agg(
      mean_a = input$mean_a,
      mean_b = input$mean_b,
      sd_a = input$sd_a,
      sd_b = input$sd_b,
      n_a = input$n_a,
      n_b = input$n_b
    )
    p
  })
  
  output$p_value <- renderText({
    p <- test_result()
    req(!is.null(p))
    format(round(p, 4), nsmall = 4)
  })
  
  output$main_plot <- renderPlot({
    # The HypothesisTesting::z_test_from_agg function draws the plot directly as a side effect.
    # We call test_result() here so the plot is executed inside the renderPlot device context.
    test_result()
  }, res = 96)
  
}

shinyApp(ui, server)