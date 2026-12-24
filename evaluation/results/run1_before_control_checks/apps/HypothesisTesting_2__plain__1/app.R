library(shiny)
library(bslib)
library(HypothesisTesting)

ui <- page_sidebar(
  title = "Z test from raw data",
  sidebar = sidebar(
    selectInput("measure", "Measurement", 
                choices = c("Sepal.Width", "Sepal.Length"), 
                selected = "Sepal.Width"),
    selectInput("species1", "Species 1", 
                choices = c("setosa", "versicolor", "virginica"), 
                selected = "versicolor"),
    selectInput("species2", "Species 2", 
                choices = c("setosa", "versicolor", "virginica"), 
                selected = "virginica")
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
    req(input$measure, input$species1, input$species2)
    
    x1 <- iris[iris$Species == input$species1, input$measure]
    x2 <- iris[iris$Species == input$species2, input$measure]
    
    # HypothesisTesting::z_test_from_data: 
    # alternative = "greater" tests if mean(x) > mean(y) (or similar depending on implementation)
    # We test if mean of species 2 is greater than mean of species 1.
    z_test_from_data(x2, x1, alternative = "greater")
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