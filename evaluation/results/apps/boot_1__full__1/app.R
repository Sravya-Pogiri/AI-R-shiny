library(shiny)
library(bslib)
library(boot)

ui <- page_sidebar(
  title = "Leave-one-out cross-validation",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Model Parameters",
    numericInput("degree", "Polynomial Degree (hp)", value = 2, min = 1, max = 5, step = 1),
    helpText("Fits a Gaussian GLM of mpg on poly(hp, degree) using mtcars data.")
  ),
  card(
    card_header("Cross-Validation Estimates"),
    layout_column_wrap(
      width = 1/2,
      value_box(
        title = "Raw CV Estimate",
        value = textOutput("cv_raw"),
        showcase = bsicons::bs_icon("graph-up"),
        theme = "primary"
      ),
      value_box(
        title = "Bias-Adjusted CV Estimate",
        value = textOutput("cv_adjusted"),
        showcase = bsicons::bs_icon("sliders"),
        theme = "info"
      )
    ),
    card_footer("Values represent the mean squared error estimated via leave-one-out cross-validation.")
  )
)

server <- function(input, output, session) {
  
  cv_results <- reactive({
    req(input$degree)
    
    # Fit the GLM model as specified
    fit <- glm(mpg ~ poly(hp, input$degree), data = mtcars)
    
    # Perform leave-one-out cross-validation using boot::cv.glm
    # Default K = nrow(data) gives leave-one-out cross-validation
    cv_res <- boot::cv.glm(mtcars, fit)
    
    cv_res$delta
  })
  
  output$cv_raw <- renderText({
    res <- cv_results()
    req(res)
    round(res[1], 4)
  })
  
  output$cv_adjusted <- renderText({
    res <- cv_results()
    req(res)
    round(res[2], 4)
  })
}

shinyApp(ui = ui, server = server)