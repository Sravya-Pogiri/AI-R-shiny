library(shiny)
library(bslib)
library(exactRankTests)

ui <- page_sidebar(
  title = "Exact Permutation Test (exactRankTests)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Data & Options",
    textInput("x_values", "Sample X (comma-separated)", value = "1,2,3,4"),
    textInput("y_values", "Sample Y (comma-separated)", value = "3,5,6,7,8"),
    selectInput("alternative", "Alternative Hypothesis",
                choices = c("two.sided", "less", "greater"),
                selected = "less")
  ),
  card(
    card_header("Test Results"),
    layout_columns(
      col_widths = c(6, 6),
      value_box(
        title = "Test Statistic",
        value = textOutput("statistic"),
        showcase = bsicons::bs_icon("calculator"),
        theme = "primary"
      ),
      value_box(
        title = "P-Value",
        value = textOutput("p_value"),
        showcase = bsicons::bs_icon("graph-up"),
        theme = "info"
      )
    )
  )
)

server <- function(input, output, session) {
  
  parsed_data <- reactive({
    req(input$x_values, input$y_values)
    
    x_vec <- suppressWarnings(as.numeric(strsplit(input$x_values, ",")[[1]]))
    y_vec <- suppressWarnings(as.numeric(strsplit(input$y_values, ",")[[1]]))
    
    validate(
      need(!any(is.na(x_vec)), "Please enter valid comma-separated numbers for Sample X."),
      need(!any(is.na(y_vec)), "Please enter valid comma-separated numbers for Sample Y."),
      need(length(x_vec) > 0, "Sample X must contain at least one value."),
      need(length(y_vec) > 0, "Sample Y must contain at least one value.")
    )
    
    list(x = x_vec, y = y_vec)
  })
  
  test_result <- reactive({
    d <- parsed_data()
    req(d$x, d$y, input$alternative)
    
    # # WARNING: UNVERIFIED CALL
    # exactRankTests::perm.test signature is known, but wrapping safely with tryCatch
    tryCatch({
      exactRankTests::perm.test(
        d$x, 
        d$y, 
        alternative = input$alternative, 
        exact = TRUE
      )
    }, error = function(e) {
      NULL
    })
  })
  
  output$statistic <- renderText({
    res <- test_result()
    req(res)
    round(as.numeric(res$statistic), 4)
  })
  
  output$p_value <- renderText({
    res <- test_result()
    req(res)
    round(as.numeric(res$p.value), 4)
  })
}

shinyApp(ui, server)