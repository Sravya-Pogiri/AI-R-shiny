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
        showcase = bsicons::bs_icon("calculator")
      ),
      value_box(
        title = "Estimated Difference (X - Y)",
        value = textOutput("difference"),
        showcase = bsicons::bs_icon("graph-up")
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
    if (is.null(res)) return("NaN")
    formatC(res$p.value, format = "f", digits = 4)
  })
  
  output$difference <- renderText({
    res <- test_results()
    if (is.null(res) || is.null(res$estimate)) return("NaN")
    formatC(res$estimate, format = "f", digits = 4)
  })
}

shinyApp(ui = ui, server = server)