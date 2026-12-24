library(shiny)
library(bslib)
library(HypothesisTesting)

ui <- page_sidebar(
  title = "Z test from summaries",
  sidebar = sidebar(
    h4("Group A"),
    numericInput("mean_a", "mean_a", value = 5),
    numericInput("sd_a", "sd_a", value = 2),
    numericInput("n_a", "n_a", value = 40),
    h4("Group B"),
    numericInput("mean_b", "mean_b", value = 5.6),
    numericInput("sd_b", "sd_b", value = 2.5),
    numericInput("n_b", "n_b", value = 50)
  ),
  card(
    card_header("P-value"),
    textOutput("p_value")
  ),
  card(
    card_header("Test Plot"),
    plotOutput("main_plot")
  )
)

server <- function(input, output, session) {
  
  test_result <- reactive({
    z_test_from_agg(
      mean1 = input$mean_a,
      sd1 = input$sd_a,
      n1 = input$n_a,
      mean2 = input$mean_b,
      sd2 = input$sd_b,
      n2 = input$n_b,
      alternative = "greater"
    )
  })
  
  output$p_value <- renderText({
    res <- test_result()
    p <- if (!is.null(res$p.value)) res$p.value else res$p_value
    round(p, 4)
  })
  
  output$main_plot <- renderPlot({
    res <- test_result()
    plot(res)
  })
  
}

shinyApp(ui, server)