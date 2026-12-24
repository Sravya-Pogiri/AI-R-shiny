library(shiny)
library(bslib)
library(HypothesisTesting)

ui <- page_sidebar(
  title = "Z Test from Data (HypothesisTesting)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Test Parameters",
    selectInput("measure", "Measurement", choices = c("Sepal.Width", "Sepal.Length"), selected = "Sepal.Width"),
    selectInput("species1", "Species 1 (sub1)", choices = c("setosa", "versicolor", "virginica"), selected = "versicolor"),
    selectInput("species2", "Species 2 (sub2)", choices = c("setosa", "versicolor", "virginica"), selected = "virginica"),
    helpText("Performs a z-test comparing the selected measurement between two species.")
  ),
  layout_columns(
    col_widths = 12,
    card(
      card_header("Z-Test Distribution & Critical Line"),
      plotOutput("main_plot", height = "450px")
    ),
    card(
      card_header("P-Value Result"),
      verbatimTextOutput("p_value")
    )
  )
)

server <- function(input, output, session) {
  
  test_result <- reactive({
    req(input$measure, input$species1, input$species2)
    
    df <- iris
    names(df)[names(df) == "Species"] <- "Species"
    
    # We use HypothesisTesting::z_test_from_data as specified.
    # Signature: z_test_from_data(data, col1, col2, sub1, sub2)
    # Inside the function:
    # V1 <- data[, col1] (we use "Species")
    # V2 <- data[, col2] (we use input$measure)
    # X <- subset(data, V1 == sub2) -> sub2 is species2
    # Y <- subset(data, V1 == sub1) -> sub1 is species1
    
    # Capture plot device and return the p-value
    # Since z_test_from_data prints and calls plot() as a side effect, 
    # calling it inside a renderPlot device captures the plot successfully.
    
    res <- NULL
    p_val <- suppressWarnings({
      capture.output({
        res <- HypothesisTesting::z_test_from_data(
          data = df,
          col1 = "Species",
          col2 = input$measure,
          sub1 = input$species1,
          sub2 = input$species2
        )
      })
    })
    
    res
  })
  
  output$main_plot <- renderPlot({
    req(test_result())
    # Re-trigger execution to draw the plot on the active shiny device
    df <- iris
    HypothesisTesting::z_test_from_data(
      data = df,
      col1 = "Species",
      col2 = input$measure,
      sub1 = input$species1,
      sub2 = input$species2
    )
  })
  
  output$p_value <- renderText({
    p <- test_result()
    req(!is.null(p))
    formatC(as.numeric(p), format = "f", digits = 4)
  })
}

shinyApp(ui, server)