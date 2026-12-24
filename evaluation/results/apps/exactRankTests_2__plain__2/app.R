library(shiny)
library(bslib)
library(exactRankTests)

ui <- page_fluid(
  theme = bs_theme(version = 5),
  titlePanel("Exact permutation test"),
  navset_tab(
    nav_panel(
      "Exact permutation test",
      sidebarLayout(
        sidebarPanel(
          textInput("x_values", "X values (comma-separated):", value = "1,2,3,4"),
          textInput("y_values", "Y values (comma-separated):", value = "3,5,6,7,8"),
          selectInput(
            "alternative", 
            "Alternative:", 
            choices = c("two.sided", "less", "greater"), 
            selected = "less"
          )
        ),
        mainPanel(
          h4("Test Statistic"),
          textOutput("statistic"),
          h4("P-value"),
          textOutput("p_value")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  parsed_data <- reactive({
    x <- suppressWarnings(as.numeric(strsplit(input$x_values, ",")[[1]]))
    y <- suppressWarnings(as.numeric(strsplit(input$y_values, ",")[[1]]))
    
    x <- x[!is.na(x)]
    y <- y[!is.na(y)]
    
    list(x = x, y = y)
  })
  
  test_result <- reactive({
    d <- parsed_data()
    req(length(d$x) > 0, length(d$y) > 0)
    
    tryCatch({
      perm.test(d$x, d$y, alternative = input$alternative, exact = TRUE)
    }, error = function(e) {
      NULL
    })
  })
  
  output$statistic <- renderText({
    res <- test_result()
    req(res)
    round(unname(res$statistic), 4)
  })
  
  output$p_value <- renderText({
    res <- test_result()
    req(res)
    round(res$p.value, 4)
  })
}

shinyApp(ui = ui, server = server)