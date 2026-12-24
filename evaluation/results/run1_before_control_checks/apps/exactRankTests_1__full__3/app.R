library(shiny)
library(bslib)
library(exactRankTests)

ui <- page_sidebar(
  title = "Exact Wilcoxon Test",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Data Inputs",
    textInput("x_values", "Sample X (comma-separated)", value = "1.1,2.2,3.3,4.1"),
    helpText("Enter numeric values separated by commas."),
    textInput("y_values", "Sample Y (comma-separated)", value = "2.5,3.9,5,6.1,7"),
    helpText("Enter numeric values separated by commas.")
  ),
  card(
    card_header("Test Results"),
    layout_column_wrap(
      width = "200px",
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
        theme = "info"
      )
    )
  )
)

server <- function(input, output, session) {
  
  parsed_data <- reactive({
    x <- as.numeric(strsplit(input$x_values, ",")[[1]])
    y <- as.numeric(strsplit(input$y_values, ",")[[1]])
    
    validate(
      need(!any(is.na(x)), "Sample X must contain valid numbers separated by commas."),
      need(!any(is.na(y)), "Sample Y must contain valid numbers separated by commas."),
      need(length(x) > 0, "Sample X cannot be empty."),
      need(length(y) > 0, "Sample Y cannot be empty.")
    )
    
    list(x = x, y = y)
  })
  
  test_result <- reactive({
    dat <- parsed_data()
    # exactRankTests::wilcox.exact two-sample test with confidence interval
    exactRankTests::wilcox.exact(
      dat$x, 
      dat$y, 
      alternative = "two.sided", 
      conf.int = TRUE
    )
  })
  
  output$p_value <- renderText({
    res <- test_result()
    req(res$p.value)
    formatC(res$p.value, digits = 4, format = "f")
  })
  
  output$difference <- renderText({
    res <- test_result()
    req(res$estimate)
    formatC(res$estimate, digits = 4, format = "f")
  })
}

shinyApp(ui = ui, server = server)