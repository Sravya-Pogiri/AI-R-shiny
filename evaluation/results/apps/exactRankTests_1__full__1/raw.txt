library(shiny)
library(bslib)
library(exactRankTests)

ui <- page_sidebar(
  title = "Exact Wilcoxon test",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Data Inputs",
    textInput("x_values", "Sample X values (comma-separated)", value = "1.1,2.2,3.3,4.1"),
    textInput("y_values", "Sample Y values (comma-separated)", value = "2.5,3.9,5,6.1,7"),
    helpText("Enter numeric values separated by commas.")
  ),
  card(
    card_header("Wilcoxon Rank Sum Test Results"),
    layout_columns(
      col_widths = c(6, 6),
      value_box(
        title = "P-value",
        value = textOutput("p_value", inline = TRUE),
        showcase = bsicons::bs_icon("graph-down"),
        theme = "primary"
      ),
      value_box(
        title = "Estimated Location Difference",
        value = textOutput("difference", inline = TRUE),
        showcase = bsicons::bs_icon("calculator"),
        theme = "secondary"
      )
    ),
    card_footer("Exact two-sided Wilcoxon rank sum test with confidence interval.")
  )
)

server <- function(input, output, session) {
  
  parsed_data <- reactive({
    x_parsed <- suppressWarnings(as.numeric(trimws(strsplit(input$x_values, ",")[[1]])))
    y_parsed <- suppressWarnings(as.numeric(trimws(strsplit(input$y_values, ",")[[1]])))
    
    validate(
      need(!any(is.na(x_parsed)), "Sample X must contain valid comma-separated numbers."),
      need(!any(is.na(y_parsed)), "Sample Y must contain valid comma-separated numbers."),
      need(length(x_parsed) > 0, "Sample X cannot be empty."),
      need(length(y_parsed) > 0, "Sample Y cannot be empty.")
    )
    
    list(x = x_parsed, y = y_parsed)
  })
  
  test_result <- reactive({
    data <- parsed_data()
    exactRankTests::wilcox.exact(
      x = data$x,
      y = data$y,
      alternative = "two.sided",
      exact = TRUE,
      conf.int = TRUE
    )
  })
  
  output$p_value <- renderText({
    res <- test_result()
    req(res$p.value)
    formatC(res$p.value, format = "f", digits = 4)
  })
  
  output$difference <- renderText({
    res <- test_result()
    req(res$estimate)
    formatC(res$estimate, format = "f", digits = 4)
  })
}

shinyApp(ui = ui, server = server)