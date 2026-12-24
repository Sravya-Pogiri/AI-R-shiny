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
    card_header("Exact Wilcoxon Rank Sum Test Results"),
    layout_column_wrap(
      width = 1/2,
      value_box(
        title = "P-Value",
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
    x <- suppressWarnings(as.numeric(strsplit(input$x_values, ",")[[1]]))
    y <- suppressWarnings(as.numeric(strsplit(input$y_values, ",")[[1]]))
    
    x <- x[!is.na(x)]
    y <- y[!is.na(y)]
    
    if (length(x) == 0 || length(y) == 0) {
      return(list(p.value = NA, estimate = NA))
    }
    
    res <- tryCatch({
      wilcox.exact(x, y, paired = FALSE, exact = TRUE, conf.int = TRUE, alternative = "two.sided")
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
    p <- test_results()$p.value
    if (is.na(p)) "N/A" else round(p, 4)
  })
  
  output$difference <- renderText({
    d <- test_results()$estimate
    if (is.na(d)) "N/A" else round(d, 4)
  })
}

shinyApp(ui, server)