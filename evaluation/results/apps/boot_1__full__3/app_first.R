library(shiny)
library(bslib)
library(boot)

ui <- page_sidebar(
  title = "Leave-One-Out Cross-Validation (cv.glm)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Model Parameters",
    numericInput("degree", "Polynomial Degree (hp):", value = 2, min = 1, max = 5, step = 1),
    helpText("Fits a GLM of mpg ~ poly(hp, degree) using mtcars and computes leave-one-out cross-validation.")
  ),
  card(
    card_header("Cross-Validation Results"),
    layout_columns(
      col_widths = c(6, 6),
      value_box(
        title = "Raw Cross-Validation Estimate",
        value = textOutput("cv_raw"),
        theme = "primary"
      ),
      value_box(
        title = "Adjusted Cross-Validation Estimate",
        value = textOutput("cv_adjusted"),
        theme = "info"
      )
    )
  )
)

server <- function(input, output, session) {
  
  cv_results <- reactive({
    req(input$degree)
    deg <- as.integer(input$degree)
    validate(
      need(!is.na(deg) && deg > 0, "Please enter a valid positive integer for the polynomial degree.")
    )
    
    # Fit glm using mtcars data as specified
    fit <- glm(mpg ~ poly(hp, deg), data = mtcars)
    
    # Compute leave-one-out cross-validation error using boot::cv.glm
    cv_res <- boot::cv.glm(mtcars, fit)
    
    cv_res$delta
  })
  
  output$cv_raw <- renderText({
    res <- cv_results()
    req(length(res) >= 1)
    formatC(res[1], format = "f", digits = 4)
  })
  
  output$cv_adjusted <- renderText({
    res <- cv_results()
    req(length(res) >= 2)
    formatC(res[2], format = "f", digits = 4)
  })
}

shinyApp(ui = ui, server = server)