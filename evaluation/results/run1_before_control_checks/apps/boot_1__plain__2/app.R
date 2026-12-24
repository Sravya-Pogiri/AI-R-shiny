library(shiny)
library(bslib)
library(boot)

ui <- page_sidebar(
  title = "Leave-one-out cross-validation",
  sidebar = sidebar(
    numericInput("degree", "Degree of Polynomial (hp):", value = 2, min = 1, max = 5, step = 1)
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
    f <- as.formula(paste("mpg ~ poly(hp,", input$degree, ")"))
    glm_fit <- glm(f, data = mtcars)
    cv_fit <- cv.glm(mtcars, glm_fit)
    cv_fit$delta
  })
  
  output$cv_raw <- renderText({
    res <- cv_results()
    format(round(res[1], 4), nsmall = 4)
  })
  
  output$cv_adjusted <- renderText({
    res <- cv_results()
    format(round(res[2], 4), nsmall = 4)
  })
}

shinyApp(ui = ui, server = server)