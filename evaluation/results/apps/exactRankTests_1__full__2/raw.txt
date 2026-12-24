library(shiny)
library(bslib)
library(exactRankTests)

ui <- page_sidebar(
  title = "Exact Wilcoxon Test Dashboard",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Data Inputs",
    textInput("x_values", "Sample X (comma-separated)", value = "1.1,2.2,3.3,4.1"),
    textInput("y_values", "Sample Y (comma-separated)", value = "2.5,3.9,5,6.1,7"),
    helpText("Enter numeric values separated by commas.")
  ),
  navset_card_tab(
    nav_panel(
      "Exact Wilcoxon test",
      layout_columns(
        col_widths = c(6, 6),
        value_box(
          title = "P-Value",
          value = textOutput("p_value"),
          showcase = bsicons::bs_icon("calculator"),
          theme = "primary"
        ),
        value_box(
          title = "Estimated Location Difference (X - Y)",
          value = textOutput("difference"),
          showcase = bsicons::bs_icon("graph-up"),
          theme = "info"
        )
      ),
      card(
        card_header("Test Details & Summary"),
        verbatimTextOutput("test_summary")
      )
    )
  )
)

server <- function(input, output, session) {
  
  parsed_data <- reactive({
    x_vec <- as.numeric(strsplit(input$x_values, ",")[[1]])
    y_vec <- as.numeric(strsplit(input$y_values, ",")[[1]])
    
    validate(
      need(!any(is.na(x_vec)), "Sample X contains non-numeric values or is empty."),
      need(!any(is.na(y_vec)), "Sample Y contains non-numeric values or is empty."),
      need(length(x_vec) > 0, "Sample X must have at least one observation."),
      need(length(y_vec) > 0, "Sample Y must have at least one observation.")
    )
    
    list(x = x_vec, y = y_vec)
  })
  
  wilcox_result <- reactive({
    data <- parsed_data()
    # exactRankTests::wilcox.exact two-sample test with confidence interval
    exactRankTests::wilcox.exact(
      x = data$x, 
      y = data$y, 
      alternative = "two.sided", 
      exact = TRUE, 
      conf.int = TRUE
    )
  })
  
  output$p_value <- renderText({
    res <- wilcox_result()
    round(res$p.value, 4)
  })
  
  output$difference <- renderText({
    res <- wilcox_result()
    if (!is.null(res$estimate)) {
      round(res$estimate, 4)
    } else {
      NA
    }
  })
  
  output$test_summary <- renderPrint({
    res <- wilcox_result()
    print(res)
  })
}

shinyApp(ui, server)