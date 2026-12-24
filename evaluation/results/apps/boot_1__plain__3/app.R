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
    req(input$degree)
    data(mtcars, package = "datasets")
    
    # Fit GLM using poly(hp, degree)
    formula_str <- sprintf("mpg ~ poly(hp, %d)", input$degree)
    fit <- glm(as.formula(formula_str), data = mtcars)
    
    # Perform leave-one-out cross-validation (K = nrow(mtcars))
    cv_res <- cv.glm(mtcars, fit, K = nrow(mtcars))
    
    cv_res$delta
  })
  
  output$cv_raw <- renderText({
    res <- cv_results()
    sprintf("%.4f", res[1])
  })
  
  output$cv_adjusted <- renderText({
    res <- cv_results()
    sprintf("%.4f", res[2])
  })
  
}

shinyApp(ui = ui, server = server)