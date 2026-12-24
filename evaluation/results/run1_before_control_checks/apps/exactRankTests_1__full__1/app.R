library(shiny)
library(bslib)
library(exactRankTests)

ui <- page_sidebar(
  title = "Exact Wilcoxon Test",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Data Input",
    textInput("x_values", "Sample X (comma-separated)", value = "1.1,2.2,3.3,4.1"),
    textInput("y_values", "Sample Y (comma-separated)", value = "2.5,3.9,5,6.1,7")
  ),
  navset_card_tab(
    nav_panel(
      "Exact Wilcoxon test",
      card(
        card_header("Test Results"),
        layout_columns(
          col_widths = c(6, 6),
          value_box(
            title = "P-Value",
            value = textOutput("p_value"),
            theme = "primary"
          ),
          value_box(
            title = "Estimated Location Difference (X - Y)",
            value = textOutput("difference"),
            theme = "info"
          )
        )
      ),
      card(
        card_header("Detailed Test Output"),
        verbatimTextOutput("test_summary")
      )
    )
  )
)

server <- function(input, output, session) {
  
  parsed_data <- reactive({
    x_vec <- suppressWarnings(as.numeric(strsplit(input$x_values, ",")[[1]]))
    y_vec <- suppressWarnings(as.numeric(strsplit(input$y_values, ",")[[1]]))
    
    validate(
      need(length(x_vec) > 0 && !any(is.na(x_vec)), "Please enter valid numeric values for Sample X."),
      need(length(y_vec) > 0 && !any(is.na(y_vec)), "Please enter valid numeric values for Sample Y.")
    )
    
    list(x = x_vec, y = y_vec)
  })
  
  test_result <- reactive({
    data <- parsed_data()
    exactRankTests::wilcox.exact(
      x = data$x,
      y = data$y,
      alternative = "two.sided",
      conf.int = TRUE
    )
  })
  
  output$p_value <- renderText({
    res <- test_result()
    sprintf("%.4f", res$p.value)
  })
  
  output$difference <- renderText({
    res <- test_result()
    if (!is.null(res$estimate)) {
      sprintf("%.4f", res$estimate)
    } else {
      "N/A"
    }
  })
  
  output$test_summary <- renderPrint({
    print(test_result())
  })
}

shinyApp(ui = ui, server = server)