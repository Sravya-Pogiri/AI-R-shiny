library(shiny)
library(bslib)
library(pROC)

ui <- page_sidebar(
  title = "ROC Curve and Best Threshold Explorer (pROC)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Analysis Controls",
    selectInput("marker", "Select Biomarker", 
                choices = c("S100B" = "s100b", "NDKA" = "ndka", "Age" = "age"), 
                selected = "s100b"),
    helpText("Select a clinical predictor variable from the aSAH dataset to evaluate its ability to predict patient outcome.")
  ),
  layout_columns(
    col_widths = c(12, 6, 6),
    card(
      card_header("ROC Curve Visualization"),
      full_screen = TRUE,
      plotOutput("main_plot", height = "400px")
    ),
    card(
      card_header("Area Under the Curve (AUC)"),
      value_box(
        title = "AUC",
        value = textOutput("auc"),
        showcase = bsicons::bs_icon("graph-up"),
        theme = "primary"
      )
    ),
    card(
      card_header("Sensitivity at Best Threshold (Youden)"),
      value_box(
        title = "Sensitivity",
        value = textOutput("sensitivity"),
        showcase = bsicons::bs_icon("check-circle"),
        theme = "success"
      )
    )
  )
)

server <- function(input, output, session) {
  
  # Load data and build ROC curve reactively based on selected marker
  roc_data <- reactive({
    data(aSAH, package = "pROC")
    req(input$marker)
    
    predictor_col <- aSAH[[input$marker]]
    response_col <- aSAH$outcome
    
    # Build ROC object using pROC::roc
    pROC::roc(response = response_col, predictor = predictor_col, quiet = TRUE)
  })
  
  # Compute AUC using pROC::auc
  auc_value <- reactive({
    r <- roc_data()
    req(r)
    res <- pROC::auc(r)
    as.numeric(res)
  })
  
  # Compute sensitivity at the best threshold using Youden's method via pROC::coords
  best_sensitivity <- reactive({
    r <- roc_data()
    req(r)
    # Get coordinates at the best Youden threshold
    coords_res <- pROC::coords(r, x = "best", best.method = "youden", ret = "sensitivity", drop = TRUE, transpose = FALSE)
    as.numeric(coords_res)
  })
  
  # Output AUC strictly as a 4-decimal rounded number with no extra text
  output$auc <- renderText({
    val <- auc_value()
    req(val)
    sprintf("%.4f", val)
  })
  
  # Output Sensitivity strictly as a 4-decimal rounded number with no extra text
  output$sensitivity <- renderText({
    val <- best_sensitivity()
    req(val)
    sprintf("%.4f", val)
  })
  
  # Render ROC plot using base plot function
  output$main_plot <- renderPlot({
    r <- roc_data()
    req(r)
    
    plot(r, col = "#0054AD", lwd = 2, main = paste("ROC Curve for", toupper(input$marker)))
    
    # Add best threshold point on the plot using Youden method
    best_coords <- pROC::coords(r, x = "best", best.method = "youden", ret = c("threshold", "specificity", "sensitivity"), transpose = FALSE)
    if (!is.null(best_coords) && nrow(best_coords) > 0) {
      points(1 - best_coords$specificity, best_coords$sensitivity, col = "red", pch = 19, cex = 1.5)
      legend("bottomright", legend = paste("Best Threshold:", round(best_coords$threshold, 3)), 
             col = "red", pch = 19, bty = "n")
    }
  }, res = 96)
  
}

shinyApp(ui = ui, server = server)