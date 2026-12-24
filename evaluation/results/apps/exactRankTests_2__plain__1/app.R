library(shiny)
library(bslib)
library(exactRankTests)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "minty"),
  titlePanel("Exact permutation test"),
  sidebarLayout(
    sidebarPanel(
      textInput("x_values", "Sample X (comma-separated):", value = "1,2,3,4"),
      textInput("y_values", "Sample Y (comma-separated):", value = "3,5,6,7,8"),
      selectInput("alternative", "Alternative:", 
                  choices = c("two.sided", "less", "greater"), 
                  selected = "less")
    ),
    mainPanel(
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

server <- function(input, output, session) {
  
  test_result <- reactive({
    req(input$x_values, input$y_values)
    
    # Parse inputs safely
    x <- suppressWarnings(as.numeric(unlist(strsplit(input$x_values, ","))))
    y <- suppressWarnings(as.numeric(unlist(strsplit(input$y_values, ","))))
    
    # Validate inputs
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
    res <- test_result()
    if (is.null(res)) return("Invalid input")
    round(res$statistic, 4)
  })
  
  output$p_value <- renderText({
    res <- test_result()
    if (is.null(res)) return("Invalid input")
    round(res$p.value, 4)
  })
}

shinyApp(ui = ui, server = server)