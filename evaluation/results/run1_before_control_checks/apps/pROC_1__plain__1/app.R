library(shiny)
library(bslib)
library(pROC)

data(aSAH)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "flatly"),
  titlePanel("ROC Curve Analysis"),
  layout_sidebar(
    sidebar = sidebar(
      selectInput(
        inputId = "marker",
        label = "Select Marker",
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
    navset_card_tab(
      nav_panel(
        title = "ROC curve and best threshold",
        plotOutput("main_plot", height = "500px")
      )
    )
  )
)

server <- function(input, output, session) {
  
  roc_data <- reactive({
    req(input$marker)
    formula <- as.formula(paste("outcome ~", input$marker))
    roc(formula, data = aSAH, quiet = TRUE)
  })
  
  best_coords <- reactive({
    r <- roc_data()
    coords(r, "best", ret = c("threshold", "sensitivity", "specificity"), best.method = "youden")
  })
  
  output$auc <- renderText({
    r <- roc_data()
    val <- auc(r)
    sprintf("%.4f", as.numeric(val))
  })
  
  output$sensitivity <- renderText({
    bc <- best_coords()
    sprintf("%.4f", bc$sensitivity)
  })
  
  output$main_plot <- renderPlot({
    r <- roc_data()
    bc <- best_coords()
    
    plot(r, col = "#2c3e50", lwd = 2, main = paste("ROC Curve for", toupper(input$marker)))
    
    # Highlight best threshold
    points(bc$specificity, bc$sensitivity, col = "#e74c3c", pch = 19, cex = 1.5)
    
    legend("bottomright", 
           legend = c(
             paste("AUC:", round(auc(r), 4)),
             paste("Best Threshold:", round(bc$threshold, 4)),
             paste("Sensitivity:", round(bc$sensitivity, 4)),
             paste("Specificity:", round(bc$specificity, 4))
           ),
           col = c("#2c3e50", "#e74c3c", "transparent", "transparent"),
           pch = c(NA, 19, NA, NA),
           lwd = c(2, NA, NA, NA),
           bg = "white")
  })
}

shinyApp(ui = ui, server = server)