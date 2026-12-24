library(shiny)
library(bslib)
library(exactRankTests)

ui <- page_sidebar(
  title = "Exact Wilcoxon Test",
  sidebar = sidebar(
    textInput("x_values", "Sample X (comma-separated):", value = "1.1,2.2,3.3,4.1"),
    textInput("y_values", "Sample Y (comma-separated):", value = "2.5,3.9,5,6.1,7")
  ),
  navset_card_tab(
    nav_panel(
      title = "Exact Wilcoxon test",
      layout_columns(
        col_widths = c(6, 6),
        card(
          card_header("P-value"),
          textOutput("p_value")
        ),
        card(
          card_header("Estimated Difference (X - Y)"),
          textOutput("difference")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  test_results <- reactive({
    req(input$x_values, input$y_values)
    
    x <- suppressWarnings(as.numeric(strsplit(input$x_values, ",")[[1]]))
    y <- suppressWarnings(as.numeric(strsplit(input$y_values, ",")[[1]]))
    
    x <- x[!is.na(x)]
    y <- y[!is.na(y)]
    
    if (length(x) == 0 || length(y) == 0) {
      return(NULL)
    }
    
    res <- tryCatch({
      wilcox.exact(x, y, exact = TRUE, conf.int = TRUE, alternative = "two.sided")
    }, error = function(e) {
      NULL
    })
    
    res
  })
  
  output$p_value <- renderText({
    res <- test_results()
    if (is.null(res)) return("Invalid input")
    round(res$p.value, 4)
  })
  
  output$difference <- renderText({
    res <- test_results()
    if (is.null(res) || is.null(res$estimate)) return("Invalid input")
    round(res$estimate, 4)
  })
}

shinyApp(ui, server)