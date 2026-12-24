library(shiny)
library(bslib)
library(HypothesisTesting)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "flatly"),
  titlePanel("Z Test from Summaries"),
  layout_sidebar(
    sidebar = sidebar(
      h4("Group A"),
      numericInput("mean_a", "Mean A", value = 5),
      numericInput("sd_a", "SD A", value = 2),
      numericInput("n_a", "Sample Size A", value = 40),
      h4("Group B"),
      numericInput("mean_b", "Mean B", value = 5.6),
      numericInput("sd_b", "SD B", value = 2.5),
      numericInput("n_b", "Sample Size B", value = 50)
    ),
    navset_card_tab(
      nav_panel(
        title = "Z test from summaries",
        layout_columns(
          col_widths = c(12, 12),
          card(
            card_header("P-value"),
            textOutput("p_value")
          ),
          card(
            card_header("Plot"),
            plotOutput("main_plot")
          )
        )
      )
    )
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
    round(res$p.value, 4)
  })
  
  output$main_plot <- renderPlot({
    res <- test_result()
    plot(res)
  })
}

shinyApp(ui = ui, server = server)