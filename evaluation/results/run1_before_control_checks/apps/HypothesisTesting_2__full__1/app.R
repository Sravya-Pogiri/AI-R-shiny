library(shiny)
library(bslib)
library(HypothesisTesting)

ui <- page_sidebar(
  title = "Z Test from Data (HypothesisTesting)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Configuration",
    selectInput("measure", "Measurement Variable", choices = c("Sepal.Width", "Sepal.Length"), selected = "Sepal.Width"),
    selectInput("species1", "Species 1 (Sub1)", choices = c("setosa", "versicolor", "virginica"), selected = "versicolor"),
    selectInput("species2", "Species 2 (Sub2)", choices = c("setosa", "versicolor", "virginica"), selected = "virginica"),
    helpText("The z test checks if the mean of Species 2 is greater than the mean of Species 1.")
  ),
  layout_columns(
    col_widths = c(12),
    card(
      card_header("Z Test Distribution Plot"),
      plotOutput("main_plot", height = "450px")
    ),
    card(
      card_header("Computed p-value"),
      textOutput("p_value")
    )
  )
)

server <- function(input, output, session) {
  
  test_result <- reactive({
    req(input$measure, input$species1, input$species2)
    
    df <- iris
    names(df)[names(df) == "Species"] <- "SpeciesCol"
    
    # We map to HypothesisTesting::z_test_from_data(data, col1, col2, sub1, sub2)
    # col1 corresponds to grouping column ("SpeciesCol")
    # col2 corresponds to measurement column (input$measure)
    # sub1 corresponds to species1, sub2 corresponds to species2
    
    # Capture printed outputs/plots safely by running inside a local environment
    p_val <- NULL
    
    # z_test_from_data prints messages and draws a plot as a side effect, and returns p
    tryCatch({
      p_val <- HypothesisTesting::z_test_from_data(
        data = df,
        col1 = "SpeciesCol",
        col2 = input$measure,
        sub1 = input$species1,
        sub2 = input$species2
      )
    }, error = function(e) {
      p_val <<- NA
    })
    
    p_val
  })
  
  output$main_plot <- renderPlot({
    req(input$measure, input$species1, input$species2)
    df <- iris
    names(df)[names(df) == "Species"] <- "SpeciesCol"
    
    # Since z_test_from_data draws the plot as a side effect inside the function call,
    # we invoke it inside renderPlot so the base-R graphics device captures it.
    HypothesisTesting::z_test_from_data(
      data = df,
      col1 = "SpeciesCol",
      col2 = input$measure,
      sub1 = input$species1,
      sub2 = input$species2
    )
  }, res = 96)
  
  output$p_value <- renderText({
    res <- test_result()
    req(!is.null(res), !is.na(res))
    as.character(round(as.numeric(res), 4))
  })
}

shinyApp(ui, server)