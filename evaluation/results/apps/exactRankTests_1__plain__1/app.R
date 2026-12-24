library(shiny)
library(bslib)
library(exactRankTests)

ui <- page_sidebar(
  title = "Exact Wilcoxon Test",
  sidebar = sidebar(
    textInput("x_values", "Sample X:", value = "1.1,2.2,3.3,4.1"),
    textInput("y_values", "Sample Y:", value = "2.5,3.9,5,6.1,7")
  ),
  card(
    card_header("Exact Two-Sided Wilcoxon Rank Sum Test"),
    layout_column_wrap(
      width = 1/2,
      value_box(
        title = "P-value",
        value = textOutput("p_value"),
        theme = "primary"
      ),
      value_box(
        title = "Estimated Difference (X - Y)",
        value = textOutput("difference"),
        theme = "info"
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
    
    if (length(x) < 1 || length(y) < 1) {
      return(list(p.value = NA, estimate = NA))
    }
    
    res <- tryCatch({
      wilcox.exact(x, y, exact = TRUE, conf.int = TRUE, alternative = "two.sided")
    }, error = function(e) {
      NULL
    })
    
    if (is.null(res)) {
      return(list(p.value = NA, estimate = NA))
    }
    
    list(
      p.value = res$p.value,
      estimate = res$estimate
    )
  })
  
  output$p_value <- renderText({
    pval <- test_results()$p.value
    if (is.na(pval)) return("N/A")
    round(pval, 4)
  })
  
  output$difference <- renderText({
    diff <- test_results()$estimate
    if (is.na(diff)) return("N/A")
    round(diff, 4)
  })
}

shinyApp(ui = ui, server = server)