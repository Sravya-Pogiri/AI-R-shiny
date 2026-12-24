library(shiny)
library(bslib)
library(exactRankTests)

ui <- page_fluid(
  theme = bs_theme(version = 5),
  navset_tab(
    nav_panel(
      "Exact permutation test",
      layout_sidebar(
        sidebar = sidebar(
          textInput("x_values", "X values:", value = "1,2,3,4"),
          textInput("y_values", "Y values:", value = "3,5,6,7,8"),
          selectInput(
            "alternative", 
            "Alternative:", 
            choices = c("two.sided", "less", "greater"), 
            selected = "less"
          )
        ),
        card(
          card_header("Test Statistic"),
          textOutput("statistic")
        ),
        card(
          card_header("P-value"),
          textOutput("p_value")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  test_results <- reactive({
    req(input$x_values, input$y_values)
    
    x <- suppressWarnings(as.numeric(trimws(unlist(strsplit(input$x_values, ",")))))
    y <- suppressWarnings(as.numeric(trimws(unlist(strsplit(input$y_values, ",")))))
    
    if (any(is.na(x)) || any(is.na(y)) || length(x) == 0 || length(y) == 0) {
      return(NULL)
    }
    
    tryCatch({
      perm.test(x, y, alternative = input$alternative, exact = TRUE)
    }, error = function(e) {
      NULL
    })
  })
  
  output$statistic <- renderText({
    res <- test_results()
    if (is.null(res)) return("")
    round(unname(res$statistic), 4)
  })
  
  output$p_value <- renderText({
    res <- test_results()
    if (is.null(res)) return("")
    round(res$p.value, 4)
  })
}

shinyApp(ui = ui, server = server)