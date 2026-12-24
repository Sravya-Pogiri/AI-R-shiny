library(shiny)
library(bslib)
library(HypothesisTesting)

ui <- page_sidebar(
  title = "Z test from raw data",
  sidebar = sidebar(
    selectInput("measure", "Measurement", choices = c("Sepal.Width", "Sepal.Length"), selected = "Sepal.Width"),
    selectInput("species1", "Species 1", choices = c("setosa", "versicolor", "virginica"), selected = "versicolor"),
    selectInput("species2", "Species 2", choices = c("setosa", "versicolor", "virginica"), selected = "virginica")
  ),
  card(
    card_header("P-value"),
    textOutput("p_value")
  ),
  card(
    card_header("Plot"),
    plotOutput("main_plot")
  )
)

server <- function(input, output, session) {
  
  test_result <- reactive({
    req(input$measure, input$species1, input$species2)
    
    x1 <- iris[iris$Species == input$species1, input$measure]
    x2 <- iris[iris$Species == input$species2, input$measure]
    
    # HypothesisTesting::z_test_from_data: 
    # H0: mu2 - mu1 <= 0, Ha: mu2 - mu1 > 0 (mean of species 2 > mean of species 1)
    res <- z_test_from_data(x1 = x1, x2 = x2, alternative = "greater")
    res
  })
  
  output$p_value <- renderText({
    res <- test_result()
    # Extract p-value and round to 4 decimal places
    p <- res$p.value
    round(p, 4)
  })
  
  output$main_plot <- renderPlot({
    res <- test_result()
    plot(res)
  })
}

shinyApp(ui = ui, server = server)