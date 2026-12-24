library(shiny)
library(bslib)
library(exactRankTests)

ui <- page_sidebar(
  title = "Exact Permutation Test",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Data & Parameters",
    textInput("x_values", "Sample X (comma-separated integers)", value = "1,2,3,4"),
    textInput("y_values", "Sample Y (comma-separated integers)", value = "3,5,6,7,8"),
    selectInput("alternative", "Alternative Hypothesis", 
                choices = c("two.sided" = "two.sided", "less" = "less", "greater" = "greater"),
                selected = "less")
  ),
  card(
    card_header("Test Results"),
    layout_column_wrap(
      width = "250px",
      value_box(
        title = "Test Statistic",
        value = textOutput("statistic"),
        theme = "primary"
      ),
      value_box(
        title = "P-Value",
        value = textOutput("p_value"),
        theme = "success"
      )
    )
  )
)

server <- function(input, output, session) {
  
  parsed_data <- reactive({
    x_parsed <- suppressWarnings(as.numeric(trimws(strsplit(input$x_values, ",")[[1]])))
    y_parsed <- suppressWarnings(as.numeric(trimws(strsplit(input$y_values, ",")[[1]])))
    
    validate(
      need(!any(is.na(x_parsed)), "Please enter valid numeric values for Sample X."),
      need(!any(is.na(y_parsed)), "Please enter valid numeric values for Sample Y."),
      need(length(x_parsed) > 0, "Sample X must contain at least one value."),
      need(length(y_parsed) > 0, "Sample Y must contain at least one value.")
    )
    
    list(x = x_parsed, y = y_parsed)
  })
  
  test_result <- reactive({
    data <- parsed_data()
    req(data$x, data$y, input$alternative)
    
    tryCatch({
      exactRankTests::perm.test(
        data$x, 
        data$y, 
        alternative = input$alternative, 
        exact = TRUE
      )
    }, error = function(e) {
      NULL
    })
  })
  
  output$statistic <- renderText({
    res <- test_result()
    validate(need(!is.null(res), "Calculation failed. Check inputs."))
    round(res$statistic, 4)
  })
  
  output$p_value <- renderText({
    res <- test_result()
    validate(need(!is.null(res), "Calculation failed. Check inputs."))
    round(res$p.value, 4)
  })
}

shinyApp(ui = ui, server = server)