library(shiny)
library(bslib)
library(pROC)

data(aSAH)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "flatly"),
  titlePanel("ROC Curve and Best Threshold"),
  
  sidebarLayout(
    sidebarPanel(
      selectInput(
        inputId = "marker",
        label = "Choose Marker:",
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
    
    mainPanel(
      plotOutput("main_plot", height = "500px")
    )
  )
)

server <- function(input, output, session) {
  
  roc_data <- reactive({
    req(input$marker)
    formula_str <- paste("outcome ~", input$marker)
    roc(as.formula(formula_str), data = aSAH, quiet = TRUE)
  })
  
  best_coords <- reactive({
    r <- roc_data()
    coords(r, "best", ret = c("threshold", "sensitivity", "specificity"), best.method = "youden")
  })
  
  output$auc <- renderText({
    r <- roc_data()
    val <- as.numeric(auc(r))
    round(val, 4)
  })
  
  output$sensitivity <- renderText({
    bc <- best_coords()
    val <- as.numeric(bc["sensitivity"])
    round(val, 4)
  })
  
  output$main_plot <- renderPlot({
    r <- roc_data()
    bc <- best_coords()
    
    plot(r, col = "#2c3e50", lwd = 3, main = paste("ROC Curve for", input$marker))
    
    # Highlight the best threshold on the plot
    sens <- as.numeric(bc["sensitivity"])
    spec <- as.numeric(bc["specificity"])
    points(spec, sens, col = "#e74c3c", pch = 19, cex = 1.5)
    
    legend("bottomright", 
           legend = c(paste("AUC:", round(as.numeric(auc(r)), 4)),
                      paste("Best Sens:", round(sens, 4)),
                      paste("Best Spec:", round(spec, 4))),
           bty = "n")
  })
}

shinyApp(ui = ui, server = server)