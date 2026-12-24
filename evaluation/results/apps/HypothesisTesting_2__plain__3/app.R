library(shiny)
library(bslib)
library(HypothesisTesting)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "flatly"),
  titlePanel("Z test from raw data"),
  sidebarLayout(
    sidebarPanel(
      selectInput("measure", "Measurement", choices = c("Sepal.Width", "Sepal.Length"), selected = "Sepal.Width"),
      selectInput("species1", "Species 1", choices = c("setosa", "versicolor", "virginica"), selected = "versicolor"),
      selectInput("species2", "Species 2", choices = c("setosa", "versicolor", "virginica"), selected = "virginica"),
      hr(),
      tags$div(
        tags$strong("P-value:"),
        textOutput("p_value", inline = TRUE)
      )
    ),
    mainPanel(
      plotOutput("main_plot")
    )
  )
)

server <- function(input, output, session) {
  
  test_result <- reactive({
    req(input$measure, input$species1, input$species2)
    
    x1 <- iris[iris$Species == input$species1, input$measure]
    x2 <- iris[iris$Species == input$species2, input$measure]
    
    # z_test_from_data: H1 is mu2 > mu1 (alternative = "greater")
    z_test_from_data(x1 = x1, x2 = x2, alternative = "greater")
  })
  
  output$p_value <- renderText({
    res <- test_result()
    p <- res$p.value
    round(p, 4)
  })
  
  output$main_plot <- renderPlot({
    res <- test_result()
    plot(res)
  })
}

shinyApp(ui = ui, server = server)