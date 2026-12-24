library(shiny)
library(bslib)
library(boot)

ui <- page_sidebar(
  title = "LOOCV with GLM",
  sidebar = sidebar(
    numericInput("degree", "Polynomial Degree of hp:", value = 2, min = 1, max = 5, step = 1)
  ),
  card(
    card_header("Leave-One-Out Cross-Validation Results"),
    layout_columns(
      val_box(
        title = "Raw LOOCV Estimate",
        value = textOutput("cv_raw"),
        theme = "primary"
      ),
      val_box(
        title = "Bias-Adjusted LOOCV Estimate",
        value = textOutput("cv_adjusted"),
        theme = "success"
      )
    )
  )
)

server <- function(input, output, session) {
  
  cv_results <- reactive({
    req(input$degree)
    # Fit GLM using formula with poly
    f <- as.formula(paste("mpg ~ poly(hp,", input$degree, ")"))
    g <- glm(f, data = mtcars)
    
    # Perform LOOCV (k = nrow(mtcars) defaults to LOOCV in cv.glm)
    cv_res <- cv.glm(mtcars, g)
    
    cv_res$delta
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

shinyApp(ui, server)