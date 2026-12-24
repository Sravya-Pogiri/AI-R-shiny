library(shiny)
library(bslib)
library(boot)

ui <- page_sidebar(
  title = "Leave-One-Out Cross-Validation (cv.glm)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Model Parameters",
    numericInput("degree", "Polynomial Degree (hp):", value = 2, min = 1, max = 5, step = 1),
    helpText("Fits a GLM of mpg on poly(hp, degree) using mtcars and computes cross-validation.")
  ),
  navset_card_tab(
    nav_panel(
      "Leave-one-out cross-validation",
      card(
        card_header("Raw Cross-Validation Estimate"),
        card_body(
          div(style = "font-size: 24px; font-weight: bold; color: #0054AD;", textOutput("cv_raw"))
        )
      ),
      card(
        card_header("Bias-Adjusted Cross-Validation Estimate"),
        card_body(
          div(style = "font-size: 24px; font-weight: bold; color: #28a745;", textOutput("cv_adjusted"))
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  cv_results <- reactive({
    req(input$degree)
    validate(
      need(input$degree >= 1, "Degree must be at least 1.")
    )
    
    data(mtcars, package = "datasets")
    
    fit <- glm(mpg ~ poly(hp, input$degree), data = mtcars)
    
    cv_res <- boot::cv.glm(mtcars, fit)
    
    cv_res$delta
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

shinyApp(ui, server)