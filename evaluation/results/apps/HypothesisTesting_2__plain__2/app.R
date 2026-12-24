library(shiny)
library(bslib)
library(HypothesisTesting)

ui <- fluidPage(
  theme = bs_theme(version = 5, preset = "flatly"),
  titlePanel("Z Test from Raw Data (iris dataset)"),
  sidebarLayout(
    sidebarPanel(
      selectInput("measure", "Measurement", 
                  choices = c("Sepal.Width", "Sepal.Length"), 
                  selected = "Sepal.Width"),
      selectInput("species1", "Species 1 (Control)", 
                  choices = c("setosa", "versicolor", "virginica"), 
                  selected = "versicolor"),
      selectInput("species2", "Species 2 (Test)", 
                  choices = c("setosa", "versicolor", "virginica"), 
                  selected = "virginica"),
      hr(),
      tags$p("Hypothesis: Mean of Species 2 > Mean of Species 1"),
      tags$p(tags$strong("P-value:")),
      textOutput("p_value")
    ),
    mainPanel(
      tabsetPanel(
        tabPanel("Z test from raw data",
                 br(),
                 plotOutput("main_plot", height = "500px")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  test_result <- reactive({
    req(input$measure, input$species1, input$species2)
    
    df1 <- iris[iris$Species == input$species1, ]
    df2 <- iris[iris$Species == input$species2, ]
    
    x1 <- df1[[input$measure]]
    x2 <- df2[[input$measure]]
    
    res <- z_test_from_data(
      x = x2, 
      y = x1, 
      alternative = "greater"
    )
    
    return(res)
  })
  
  output$p_value <- renderText({
    res <- test_result()
    p_val <- res$p.value
    if (is.null(p_val) || is.na(p_val)) return("N/A")
    format(round(p_val, 4), nsmall = 4)
  })
  
  output$main_plot <- renderPlot({
    res <- test_result()
    plot(res)
  })
  
}

shinyApp(ui = ui, server = server)