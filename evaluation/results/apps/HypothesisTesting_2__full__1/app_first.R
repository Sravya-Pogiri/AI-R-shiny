library(shiny)
library(bslib)
library(HypothesisTesting)

ui <- page_sidebar(
  title = "Z Test from Raw Data (iris)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Controls",
    selectInput("measure", "Measurement", choices = c("Sepal.Width", "Sepal.Length"), selected = "Sepal.Width"),
    selectInput("species1", "Species 1 (sub1)", choices = c("setosa", "versicolor", "virginica"), selected = "versicolor"),
    selectInput("species2", "Species 2 (sub2)", choices = c("setosa", "versicolor", "virginica"), selected = "virginica")
  ),
  layout_columns(
    col_widths = 12,
    card(
      card_header("Z Test Plot"),
      plotOutput("main_plot", height = "450px")
    ),
    card(
      card_header("P-Value"),
      textOutput("p_value")
    )
  )
)

server <- function(input, output, session) {
  
  # Reactive execution of z_test_from_data
  # The source function prints to console and opens a base R plot device, 
  # and returns the p-value. We wrap it inside renderPlot to capture the plot,
  # and use a separate reactive or isolate for the p-value text to avoid duplicate execution.
  
  test_result <- reactive({
    req(input$measure, input$species1, input$species2)
    
    # We pass the built-in iris dataset
    # col1 = "Species", col2 = input$measure
    # sub1 = input$species1, sub2 = input$species2
    # Note: The source implementation subsets: X <- subset(data, V1 == sub2) and Y <- subset(data, V1 == sub1)
    # Therefore, testing if mean(species2) > mean(species1) corresponds to sub2 and sub1.
    
    # Capture return value (p-value) while suppressing unwanted console prints if desired, 
    # but the package function uses print() internally.
    p_val <- HypothesisTesting::z_test_from_data(
      data = iris,
      col1 = "Species",
      col2 = input$measure,
      sub1 = input$species1,
      sub2 = input$species2
    )
    
    return(p_val)
  })
  
  output$main_plot <- renderPlot({
    # Call the reactive expression to ensure dependency tracking and plot generation
    # Since z_test_from_data directly calls plot() and abline() inside its body,
    # calling it inside renderPlot captures the base R graphics device output correctly.
    test_result()
  })
  
  output$p_value <- renderText({
    p <- test_result()
    req(is.numeric(p))
    round(p, 4)
  })
}

shinyApp(ui, server)