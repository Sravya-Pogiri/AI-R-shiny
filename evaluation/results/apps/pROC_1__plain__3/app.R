library(shiny)
library(bslib)
library(pROC)

ui <- page_fluid(
  theme = bs_theme(version = 5, bootswatch = "cosmo"),
  titlePanel("ROC curve and best threshold"),
  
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
        tags$b("AUC:"), textOutput("auc", inline = TRUE)
      ),
      tags$div(
        tags$b("Sensitivity at Best Threshold (Youden):"), textOutput("sensitivity", inline = TRUE)
      )
    ),
    
    card(
      card_header("ROC Curve"),
      plotOutput("main_plot", height = "500px")
    )
  )
)

server <- function(input, output, session) {
  
  # Reactive calculation for the ROC object
  roc_obj <- reactive({
    data(aSAH, package = "pROC")
    marker_var <- input$marker
    pROC::roc(aSAH$outcome, aSAH[[marker_var]], quiet = TRUE)
  })
  
  # Reactive calculation for best coordinates using Youden
  best_coords <- reactive({
    pROC::coords(roc_obj(), "best", ret = c("threshold", "sensitivity", "specificity"), best.method = "youden")
  })
  
  # Output: AUC (number only, rounded to 4 decimal places)
  output$auc <- renderText({
    auc_val <- pROC::auc(roc_obj())
    round(as.numeric(auc_val), 4)
  })
  
  # Output: Sensitivity (number only, rounded to 4 decimal places)
  output$sensitivity <- renderText({
    sens_val <- best_coords()["sensitivity"]
    round(as.numeric(sens_val), 4)
  })
  
  # Output: ROC Plot
  output$main_plot <- renderPlot({
    r <- roc_obj()
    bc <- best_coords()
    
    plot(r, print.auc = FALSE, col = "#2c3e50", lwd = 3, main = paste("ROC Curve for", toupper(input$marker)))
    
    # Optionally highlight the best threshold point on the curve
    if (!is.null(bc) && length(bc) >= 3) {
      # coords returns specificity, sensitivity, threshold depending on ret order, 
      # but let's extract safely by names if available
      sens <- bc["sensitivity"]
      spec <- bc["specificity"]
      points(spec, sens, col = "#e74c3c", pch = 19, cex = 1.5)
      legend("bottomright", legend = paste("Best Youden (Sens:", round(sens, 2), "Spec:", round(spec, 2), ")"), 
             col = "#e74c3c", pch = 19, bty = "n")
    }
  })
}

shinyApp(ui = ui, server = server)