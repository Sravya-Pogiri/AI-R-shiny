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
      "Exact Wilcoxon test",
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
    x <- suppressWarnings(as.numeric(unlist(strsplit(input$x_values, ","))))
    y <- suppressWarnings(as.numeric(unlist(strsplit(input$y_values, ","))))
    
    x <- x[!is.na(x)]
    y <- y[!is.na(y)]
    
    if (length(x) == 0 || length(y) == 0) {
      return(list(p.value = NA, estimate = NA))
    }
    
    res <- tryCatch({
      wilcox.exact(x, y, alternative = "two.sided", conf.int = TRUE, exact = TRUE)
    }, error = function(e) {
      list(p.value = NA, estimate = NA)
    })
    
    list(
      p.value = res$p.value,
      estimate = if(!is.null(res$estimate)) res$estimate else NA
    )
  })
  
  output$p_value <- renderText({
    pval <- test_results()$p.value
    if (is.na(pval)) return("NA")
    sprintf("%.4f", pval)
  })
  
  output$difference <- renderText({
    diff <- test_results()$estimate
    if (is.na(diff)) return("NA")
    sprintf("%.4f", diff)
  })
}

shinyApp(ui, server)