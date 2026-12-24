library(shiny)
library(bslib)
library(HypothesisTesting)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "flatly"),
  titlePanel("Z test from summaries"),
  sidebarLayout(
    sidebarPanel(
      h4("Group A"),
      numericInput("mean_a", "Mean A", value = 5),
      numericInput("sd_a", "SD A", value = 2),
      numericInput("n_a", "Sample Size A", value = 40),
      hr(),
      h4("Group B"),
      numericInput("mean_b", "Mean B", value = 5.6),
      numericInput("sd_b", "SD B", value = 2.5),
      numericInput("n_b", "Sample Size B", value = 50)
    ),
    mainPanel(
      tabsetPanel(
        tabPanel(
          "Z test from summaries",
          br(),
          h5("P-value:"),
          textOutput("p_value"),
          br(),
          plotOutput("main_plot")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  test_result <- reactive({
    z_test_from_agg(
      mean_a = input$mean_a,
      sd_a = input$sd_a,
      n_a = input$n_a,
      mean_b = input$mean_b,
      sd_b = input$sd_b,
      n_b = input$n_b,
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