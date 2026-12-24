library(shiny)
library(bslib)
library(boot)

ui <- page_sidebar(
  title = "Leave-One-Out Cross-Validation (cv.glm)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Model Parameters",
    numericInput("degree", "Polynomial Degree (hp):", value = 2, min = 1, max = 5, step = 1),
    helpText("Fits a GLM of mpg on poly(hp, degree) using mtcars and calculates leave-one-out CV error.")
  ),
  card(
    card_header("Cross-Validation Results"),
    layout_columns(
      col_widths = c(6, 6),
      value_box(
        title = "Raw CV Estimate",
        value = textOutput("cv_raw"),
        showcase = bsicons::bs_icon("calculator"),
        theme = "primary"
      ),
      value_box(
        title = "Adjusted CV Estimate",
        value = textOutput("cv_adjusted"),
        showcase = bsicons::bs_icon("sliders"),
        theme = "info"
      )
    ),
    card_footer("Results update automatically when the degree changes.")
  )
)

server <- function(input, output, session) {
  
  cv_results <- reactive({
    req(input$degree)
    deg <- as.integer(input$degree)
    validate(
      need(!is.na(deg) && deg > 0, "Please enter a valid positive integer for the polynomial degree.")
    )
    
    # Fit GLM using mtcars data
    fit <- glm(mpg ~ poly(hp, deg), data = mtcars)
    
    # Compute cross-validation using boot::cv.glm (leave-one-out by default when K is omitted)
    cv_out <- boot::cv.glm(mtcars, fit)
    
    cv_out$delta
  })
  
  output$cv_raw <- renderText({
    res <- cv_results()
    req(length(res) >= 1)
    format(round(res[1], 4), nsmall = 4)
  })
  
  output$cv_adjusted <- renderText({
    res <- cv_results()
    req(length(res) >= 2)
    format(round(res[2], 4), nsmall = 4)
  })
}

shinyApp(ui = ui, server = server)