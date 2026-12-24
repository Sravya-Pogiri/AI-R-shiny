library(shiny)
library(boot)
library(bslib)

ui <- page_sidebar(
  title = "Leave-One-Out Cross-Validation (cv.glm)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Model Parameters",
    numericInput("degree", "Polynomial Degree (hp):", value = 2, min = 1, max = 5, step = 1),
    helpText("Fits a GLM of mpg ~ poly(hp, degree) using mtcars and computes leave-one-out cross-validation.")
  ),
  navset_card_tab(
    nav_panel(
      "Leave-one-out cross-validation",
      card(
        card_header("Raw Cross-Validation Estimate"),
        card_body(
          verbatimTextOutput("cv_raw")
        )
      ),
      card(
        card_header("Adjusted Cross-Validation Estimate"),
        card_body(
          verbatimTextOutput("cv_adjusted")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  cv_result <- reactive({
    req(input$degree)
    validate(
      need(input$degree > 0 && input$degree <= 5, "Degree must be between 1 and 5.")
    )
    
    # Fit glm model using mtcars as required
    fit <- glm(mpg ~ poly(hp, input$degree), data = mtcars)
    
    # Run boot::cv.glm for leave-one-out cross-validation (default K = nrow(data))
    cv_res <- boot::cv.glm(mtcars, fit)
    
    cv_res$delta
  })
  
  output$cv_raw <- renderText({
    res <- cv_result()
    req(res)
    round(res[1], 4)
  })
  
  output$cv_adjusted <- renderText({
    res <- cv_result()
    req(res)
    round(res[2], 4)
  })
}

shinyApp(ui = ui, server = server)