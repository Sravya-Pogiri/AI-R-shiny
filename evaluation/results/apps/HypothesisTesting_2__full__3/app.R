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
    selectInput("species2", "Species 2 (sub2)", choices = c("setosa", "versicolor", "virginica"), selected = "virginica"),
    helpText("Select measurements and species to compare via HypothesisTesting::z_test_from_data.")
  ),
  layout_columns(
    col_widths = c(12),
    card(
      card_header("Z Test Plot"),
      plotOutput("main_plot", height = "450px")
    )
  ),
  layout_columns(
    col_widths = c(12),
    card(
      card_header("P-Value"),
      textOutput("p_value")
    )
  )
)

server <- function(input, output, session) {

  # Execute the z_test_from_data function from HypothesisTesting package reactively.
  # The function prints to stdout (zeta and p-value) and draws a base R plot as a side effect.
  test_result <- reactive({
    req(input$measure, input$species1, input$species2)
    
    # Validation to ensure species are distinct
    validate(
      need(input$species1 != input$species2, "Please select two different species for comparison.")
    )
    
    # Call the black-box function from HypothesisTesting package
    # Signature: z_test_from_data(data, col1, col2, sub1, sub2)
    # col1 = "Species", col2 = input$measure
    # sub1 = input$species1, sub2 = input$species2
    p_val <- HypothesisTesting::z_test_from_data(
      data = iris,
      col1 = "Species",
      col2 = input$measure,
      sub1 = input$species1,
      sub2 = input$species2
    )
    
    return(p_val)
  })

  # Render the exact plot drawn by the package function as a side effect
  output$main_plot <- renderPlot({
    # We call test_result() to trigger the reactive evaluation which invokes the plotting code inside z_test_from_data
    # Since z_test_from_data draws directly to the active graphics device, we wrap it cleanly.
    p_val <- test_result()
    # If the function returns the p-value, the side-effect plot is captured by renderPlot.
  })

  # Render the p-value output showing only the number rounded to 4 decimal places
  output$p_value <- renderText({
    p <- test_result()
    req(!is.null(p))
    format(round(as.numeric(p), 4), nsmall = 4)
  })
}

shinyApp(ui = ui, server = server)