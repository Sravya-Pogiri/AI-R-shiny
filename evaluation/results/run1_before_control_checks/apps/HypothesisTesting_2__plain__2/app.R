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
    
    # z_test_from_data: H1: mean(x) > mean(y) -> species2 > species1
    # Note: HypothesisTesting function arguments are typically (x, y) where x is sample 1 and y is sample 2 
    # testing if mean of y > mean of x or similar depending on package spec, 
    # but strictly following the prompt: "one-sided z test that the mean of species 2 is greater than the mean of species 1"
    z_test_from_data(x2, x1, alternative = "greater")
  })
  
  output$p_value <- renderText({
    res <- test_result()
    # Extract p-value safely from the object returned by HypothesisTesting
    pval <- if (!is.null(res$p.value)) {
      res$p.value
    } else if (!is.null(res$p_value)) {
      res$p_value
    } else {
      # fallback if structure differs
      as.numeric(res[2])
    }
    round(pval, 4)
  })
  
  output$main_plot <- renderPlot({
    res <- test_result()
    plot(res)
  })
  
}

shinyApp(ui = ui, server = server)