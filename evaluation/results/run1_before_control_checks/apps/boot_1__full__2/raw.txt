library(shiny)
library(boot)
library(bslib)

ui <- page_sidebar(
  title = "Leave-one-out Cross-Validation (cv.glm)",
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
        card_header("Cross-Validation Error Estimates"),
        layout_column_wrap(
          width = "250px",
          value_box(
            title = "Raw CV Estimate",
            value = textOutput("cv_raw"),
            showcase = bsicons::bs_icon("graph-up"),
            theme = "primary"
          ),
          value_box(
            title = "Adjusted CV Estimate",
            value = textOutput("cv_adjusted"),
            showcase = bsicons::bs_icon("shield-check"),
            theme = "success"
          )
        ),
        p("The raw cross-validation estimate of prediction error and the bias-adjusted estimate computed via boot::cv.glm.")
      ),
      card(
        card_header("Model Summary & Diagnostic"),
        verbatimTextOutput("model_summary")
      )
    )
  )
)

server <- function(input, output, session) {
  
  cv_results <- reactive({
    req(input$degree)
    validate(
      need(input$degree >= 1 && input$degree <= 5, "Degree must be between 1 and 5.")
    )
    
    data("mtcars", package = "datasets")
    
    # Fit the GLM using poly on hp
    fit <- glm(mpg ~ poly(hp, input$degree), data = mtcars)
    
    # Compute leave-one-out cross-validation using boot::cv.glm (K = nrow(mtcars))
    cv_res <- boot::cv.glm(mtcars, fit, K = nrow(mtcars))
    
    list(
      delta = cv_res$delta,
      fit = fit
    )
  })
  
  output$cv_raw <- renderText({
    res <- cv_results()
    round(res$delta[1], 4)
  })
  
  output$cv_adjusted <- renderText({
    res <- cv_results()
    round(res$delta[2], 4)
  })
  
  output$model_summary <- renderPrint({
    res <- cv_results()
    summary(res$fit)
  })
}

shinyApp(ui = ui, server = server)