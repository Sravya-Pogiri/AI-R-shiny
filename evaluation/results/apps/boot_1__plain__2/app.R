library(shiny)
library(bslib)
library(boot)

ui <- page_sidebar(
  title = "Leave-one-out cross-validation",
  sidebar = sidebar(
    numericInput("degree", "Degree of polynomial for hp:", value = 2, min = 1, max = 5, step = 1)
  ),
  card(
    card_header("Raw Cross-Validation Estimate"),
    textOutput("cv_raw")
  ),
  card(
    card_header("Bias-Adjusted Cross-Validation Estimate"),
    textOutput("cv_adjusted")
  )
)

server <- function(input, output, session) {
  
  cv_results <- reactive({
    deg <- input$degree
    req(deg)
    
    # Fit a generalized linear model
    fit <- glm(mpg ~ poly(hp, deg), data = mtcars)
    
    # Perform leave-one-out cross-validation
    cv_fit <- cv.glm(mtcars, fit)
    
    # cv.glm returns a list where delta has two elements:
    # 1. raw cross-validation estimate
    # 2. adjusted cross-validation estimate
    cv_fit$delta
  })
  
  output$cv_raw <- renderText({
    res <- cv_results()
    round(res[1], 4)
  })
  
  output$cv_adjusted <- renderText({
    res <- cv_results()
    round(res[2], 4)
  })
}

shinyApp(ui = ui, server = server)