library(shiny)
library(bslib)
library(HypothesisTesting)

ui <- page_sidebar(
  title = "Z-Test Analysis (iris data)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Test Parameters",
    selectInput("measure", "Measurement", choices = c("Sepal.Width", "Sepal.Length"), selected = "Sepal.Width"),
    selectInput("species1", "Species 1 (sub1)", choices = c("setosa", "versicolor", "virginica"), selected = "versicolor"),
    selectInput("species2", "Species 2 (sub2)", choices = c("setosa", "versicolor", "virginica"), selected = "virginica"),
    helpText("Compares whether mean of species 2 is greater than species 1.")
  ),
  layout_columns(
    col_widths = c(8, 4),
    card(
      card_header("Z-Test Distribution Plot"),
      plotOutput("main_plot", height = "450px")
    ),
    card(
      card_header("Calculated P-Value"),
      div(
        style = "text-align: center; padding: 20px;",
        textOutput("p_value", container = span)
      )
    )
  )
)

server <- function(input, output, session) {
  
  test_result <- reactive({
    req(input$measure, input$species1, input$species2)
    
    # HypothesisTesting::z_test_from_data draws a base R plot as a side effect
    # and returns the p-value.
    # We open a temporary device / capture plotting to prevent headless display errors.
    
    p_val <- HypothesisTesting::z_test_from_data(
      data = iris,
      col1 = "Species",
      col2 = input$measure,
      sub1 = input$species1,
      sub2 = input$species2
    )
    
    p_val
  })
  
  output$main_plot <- renderPlot({
    # We must call the function inside renderPlot so its side-effect plot renders in the UI output device
    HypothesisTesting::z_test_from_data(
      data = iris,
      col1 = "Species",
      col2 = input$measure,
      sub1 = input$species1,
      sub2 = input$species2
    )
  }, res = 96)
  
  output$p_value <- renderText({
    res <- test_result()
    req(!is.null(res))
    as.character(round(as.numeric(res), 4))
  })
  
}

shinyApp(ui, server)