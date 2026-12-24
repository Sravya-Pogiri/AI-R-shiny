library(shiny)
library(bslib)
library(exactRankTests)

ui <- page_fluid(
  theme = bs_theme(version = 5),
  title = "Exact Permutation Test",
  navset_pill(
    nav_panel(
      "Exact permutation test",
      layout_sidebar(
        sidebar = sidebar(
          textInput("x_values", "X values (comma-separated):", value = "1,2,3,4"),
          textInput("y_values", "Y values (comma-separated):", value = "3,5,6,7,8"),
          selectInput(
            "alternative", 
            "Alternative:", 
            choices = c("two.sided", "less", "greater"), 
            selected = "less"
          )
        ),
        card(
          card_header("Test Statistic"),
          card_body(
            textOutput("statistic")
          )
        ),
        card(
          card_header("P-value"),
          card_body(
            textOutput("p_value")
          )
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  test_results <- reactive({
    req(input$x_values, input$y_values)
    
    x <- suppressWarnings(as.numeric(unlist(strsplit(input$x_values, ","))))
    y <- suppressWarnings(as.numeric(unlist(strsplit(input$y_values, ","))))
    
    x <- x[!is.na(x)]
    y <- y[!is.na(y)]
    
    if (length(x) == 0 || length(y) == 0) {
      return(NULL)
    }
    
    res <- tryCatch({
      perm.test(x, y, alternative = input$alternative, exact = TRUE)
    }, error = function(e) {
      NULL
    })
    
    res
  })
  
  output$statistic <- renderText({
    res <- test_results()
    if (is.null(res)) return("N/A")
    format(round(unname(res$statistic), 4), nsmall = 4)
  })
  
  output$p_value <- renderText({
    res <- test_results()
    if (is.null(res)) return("N/A")
    format(round(res$p.value, 4), nsmall = 4)
  })
}

shinyApp(ui = ui, server = server)