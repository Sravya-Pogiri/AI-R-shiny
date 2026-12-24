library(shiny)
library(bslib)
library(pROC)

data(aSAH)

ui <- page_fluid(
  theme = bs_theme(version = 5, bootswatch = "cosmo"),
  titlePanel("ROC Curve Analysis"),
  
  layout_sidebar(
    sidebar = sidebar(
      selectInput(
        inputId = "marker",
        label = "Select Marker:",
        choices = c("s100b", "ndka", "age"),
        selected = "s100b"
      ),
      hr(),
      tags$div(
        tags$strong("AUC: "), textOutput("auc", inline = TRUE)
      ),
      tags$div(
        tags$strong("Sensitivity (Youden): "), textOutput("sensitivity", inline = TRUE)
      )
    ),
    
    card(
      card_header("ROC curve and best threshold"),
      card_body(
        plotOutput("main_plot", height = "500px")
      )
    )
  )
)

server <- function(input, output, session) {
  
  # Reactive calculation for ROC curve
  roc_obj <- reactive({
    req(input$marker)
    formula <- as.formula(paste("outcome ~", input$marker))
    roc(formula, data = aSAH, quiet = TRUE)
  })
  
  # Reactive calculation for coordinates (Youden)
  best_coords <- reactive({
    r <- roc_obj()
    coords(r, "best", ret = c("threshold", "sensitivity", "specificity"), 
           best.method = "youden", transpose = FALSE)
  })
  
  # Output: AUC (number only, rounded to 4 decimal places)
  output$auc <- renderText({
    r <- roc_obj()
    val <- as.numeric(auc(r))
    round(val, 4)
  })
  
  # Output: Sensitivity (number only, rounded to 4 decimal places)
  output$sensitivity <- renderText({
    bc <- best_coords()
    val <- bc$sensitivity[1]
    round(val, 4)
  })
  
  # Output: Main plot
  output$main_plot <- renderPlot({
    r <- roc_obj()
    bc <- best_coords()
    
    plot(r, col = "#2c3e50", lwd = 3, main = paste("ROC Curve for", toupper(input$marker)))
    
    # Highlight best threshold on the plot
    points(bc$specificity[1], bc$sensitivity[1], pch = 19, col = "#e74c3c", cex = 1.5)
    
    legend("bottomright", 
           legend = c(
             paste("AUC:", round(as.numeric(auc(r)), 4)),
             paste("Best Threshold:", round(bc$threshold[1], 4)),
             paste("Sens:", round(bc$sensitivity[1], 4)),
             paste("Spec:", round(bc$specificity[1], 4))
           ),
           col = c(NA, "#e74c3c", NA, NA),
           pch = c(NA, 19, NA, NA),
           bty = "n")
  })
}

shinyApp(ui = ui, server = server)