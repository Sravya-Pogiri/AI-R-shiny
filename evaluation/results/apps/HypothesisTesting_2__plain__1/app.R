library(shiny)
library(bslib)
library(HypothesisTesting)

ui <- fluidPage(
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  titlePanel("Z test from raw data"),
  sidebarLayout(
    sidebarPanel(
      selectInput("measure", "Measurement:", choices = c("Sepal.Width", "Sepal.Length"), selected = "Sepal.Width"),
      selectInput("species1", "Species 1:", choices = c("setosa", "versicolor", "virginica"), selected = "versicolor"),
      selectInput("species2", "Species 2:", choices = c("setosa", "versicolor", "virginica"), selected = "virginica"),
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
    data <- iris
    x1 <- data[data$Species == input$species1, input$measure]
    x2 <- data[data$Species == input$species2, input$measure]
    
    z_test_from_data(x1 = x1, x2 = x2, alternative = "greater")
  })
  
  output$p_value <- renderText({
    res <- test_result()
    p_val <- if (!is.null(res$p.value)) res$p.value else res$p_value
    round(p_val, 4)
  })
  
  output$main_plot <- renderPlot({
    res <- test_result()
    plot(res)
  })
}

shinyApp(ui = ui, server = server)