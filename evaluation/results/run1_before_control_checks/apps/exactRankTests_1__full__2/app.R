library(shiny)
library(bslib)
library(exactRankTests)

ui <- page_sidebar(
  title = "Exact Wilcoxon Test",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Data Inputs",
    textInput("x_values", "Sample X (comma-separated)", value = "1.1,2.2,3.3,4.1"),
    textInput("y_values", "Sample Y (comma-separated)", value = "2.5,3.9,5,6.1,7")
  ),
  card(
    card_header("Test Results"),
    layout_column_wrap(
      width = 1/2,
      value_box(
        title = "P-Value",
        value = textOutput("p_value"),
        showcase = bsicons::bs_icon("calculator"),
        theme = "primary"
      ),
      value_box(
        title = "Estimated Difference (X - Y)",
        value = textOutput("difference"),
        showcase = bsicons::bs_icon("graph-up"),
        theme = "success"
      )
    )
  )
)

server <- function(input, output, session) {
  
  parsed_data <- reactive({
    x <- as.numeric(strsplit(input$x_values, ",")[[1]])
    y <- as.numeric(strsplit(input$y_values, ",")[[1]])
    
    validate(
      need(!any(is.na(x)), "Please enter valid numeric values for Sample X."),
      need(!any(is.na(y)), "Please enter valid numeric values for Sample Y."),
      need(length(x) > 0, "Sample X must contain at least one value."),
      need(length(y) > 0, "Sample Y must contain at least one value.")
    )
    
    list(x = x, y = y)
  })
  
  test_result <- reactive({
    dat <- parsed_data()
    # exactRankTests::wilcox.exact invocation
    exactRankTests::wilcox.exact(
      dat$x, 
      dat$y, 
      alternative = "two.sided", 
      exact = TRUE, 
      conf.int = TRUE
    )
  })
  
  output$p_value <- renderText({
    res <- test_result()
    round(res$p.value, 4)
  })
  
  output$difference <- renderText({
    res <- test_result()
    if (!is.null(res$estimate)) {
      round(res$estimate, 4)
    } else {
      NA_real_
    }
  })
}

shinyApp(ui, server)