library(shiny)
library(bslib)
library(exactRankTests)

ui <- page_sidebar(
  title = "Exact Wilcoxon Test Dashboard",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Data Input",
    textInput("x_values", "Sample X (comma-separated):", value = "1.1,2.2,3.3,4.1"),
    textInput("y_values", "Sample Y (comma-separated):", value = "2.5,3.9,5,6.1,7"),
    helpText("Enter numeric values separated by commas.")
  ),
  layout_columns(
    col_widths = 6,
    card(
      card_header("p-value"),
      card_body(
        verbatimTextOutput("p_value")
      )
    ),
    card(
      card_header("Estimated Location Difference"),
      card_body(
        verbatimTextOutput("difference")
      )
    )
  )
)

server <- function(input, output, session) {
  
  test_result <- reactive({
    x_parsed <- suppressWarnings(as.numeric(strsplit(input$x_values, ",")[[1]]))
    y_parsed <- suppressWarnings(as.numeric(strsplit(input$y_values, ",")[[1]]))
    
    validate(
      need(length(x_parsed) > 0 && !any(is.na(x_parsed)), "Please enter valid numeric values for Sample X."),
      need(length(y_parsed) > 0 && !any(is.na(y_parsed)), "Please enter valid numeric values for Sample Y.")
    )
    
    exactRankTests::wilcox.exact(x_parsed, y_parsed, alternative = "two.sided", conf.int = TRUE)
  })
  
  output$p_value <- renderText({
    res <- test_result()
    req(res$p.value)
    format(round(res$p.value, 4), nsmall = 4)
  })
  
  output$difference <- renderText({
    res <- test_result()
    req(res$estimate)
    format(round(res$estimate, 4), nsmall = 4)
  })
}

shinyApp(ui, server)