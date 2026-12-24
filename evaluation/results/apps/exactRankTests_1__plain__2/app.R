library(shiny)
library(bslib)
library(exactRankTests)

ui <- page_sidebar(
  title = "Exact Wilcoxon Test",
  theme = bs_theme(version = 5, preset = "flatly"),
  sidebar = sidebar(
    textInput(
      inputId = "x_values",
      label = "Sample X (comma-separated):",
      value = "1.1,2.2,3.3,4.1"
    ),
    textInput(
      inputId = "y_values",
      label = "Sample Y (comma-separated):",
      value = "2.5,3.9,5,6.1,7"
    )
  ),
  navset_card_tab(
    nav_panel(
      title = "Exact Wilcoxon test",
      layout_columns(
        col_widths = c(6, 6),
        card(
          card_header("P-value"),
          card_body(
            class = "fs-3 text-center",
            textOutput("p_value")
          )
        ),
        card(
          card_header("Estimated Difference (X - Y)"),
          card_body(
            class = "fs-3 text-center",
            textOutput("difference")
          )
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  test_result <- reactive({
    x <- suppressWarnings(as.numeric(trimws(unlist(strsplit(input$x_values, ",")))))
    y <- suppressWarnings(as.numeric(trimws(unlist(strsplit(input$y_values, ",")))))
    
    x <- x[!is.na(x)]
    y <- y[!is.na(y)]
    
    if (length(x) == 0 || length(y) == 0) {
      return(NULL)
    }
    
    tryCatch({
      wilcox.exact(x, y, conf.int = TRUE, exact = TRUE)
    }, error = function(e) {
      NULL
    })
  })
  
  output$p_value <- renderText({
    res <- test_result()
    if (is.null(res)) return("Invalid input")
    round(res$p.value, 4)
  })
  
  output$difference <- renderText({
    res <- test_result()
    if (is.null(res) || is.null(res$estimate)) return("Invalid input")
    round(res$estimate, 4)
  })
}

shinyApp(ui = ui, server = server)