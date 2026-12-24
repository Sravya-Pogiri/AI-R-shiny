library(shiny)
library(bslib)
library(pROC)

ui <- page_sidebar(
  title = "ROC Curve and Best Threshold Analyzer",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Controls",
    selectInput("marker", "Marker", choices = c("s100b", "ndka", "age"), selected = "s100b"),
    helpText("Select a clinical marker from the aSAH dataset to compute the ROC curve, AUC, and optimal Youden threshold automatically.")
  ),
  layout_columns(
    col_widths = c(8, 4),
    card(
      card_header("ROC Curve Visualization"),
      full_screen = TRUE,
      plotOutput("main_plot", height = "450px")
    ),
    card(
      card_header("Metrics Summary"),
      card_body(
        div(
          class = "mb-3",
          tags$strong("Area Under Curve (AUC):"),
          div(style = "font-size: 1.5rem; font-weight: bold; color: #0054AD;", textOutput("auc", inline = TRUE))
        ),
        div(
          class = "mb-3",
          tags$strong("Sensitivity at Best Threshold (Youden):"),
          div(style = "font-size: 1.5rem; font-weight: bold; color: #28a745;", textOutput("sensitivity", inline = TRUE))
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  # Reactive dataset loading & ROC curve building
  roc_data <- reactive({
    data(aSAH, package = "pROC")
    req(input$marker)
    
    # Extract response and predictor dynamically based on input$marker
    response_vec <- aSAH$outcome
    predictor_vec <- aSAH[[input$marker]]
    
    # Guard against invalid predictors
    req(!is.null(predictor_vec))
    
    # Call pROC::roc as a black box
    pROC::roc(response = response_vec, predictor = predictor_vec, quiet = TRUE)
  })
  
  # Reactive AUC calculation using pROC::auc
  auc_val <- reactive({
    roc_obj <- roc_data()
    req(roc_obj)
    
    # Call pROC::auc on the roc object
    res_auc <- pROC::auc(roc_obj)
    as.numeric(res_auc)
  })
  
  # Reactive coords calculation using pROC::coords for Youden best threshold
  best_coords <- reactive({
    roc_obj <- roc_data()
    req(roc_obj)
    
    # Get coordinates at the best threshold using Youden method
    # ret asks for specificity, sensitivity, threshold, etc.
    pROC::coords(roc_obj, "best", best.method = "youden", ret = c("threshold", "specificity", "sensitivity"), transpose = FALSE)
  })
  
  # Output: AUC value (pure number, rounded to 4 decimal places)
  output$auc <- renderText({
    val <- auc_val()
    req(!is.na(val))
    sprintf("%.4f", val)
  })
  
  # Output: Sensitivity at best threshold (pure number, rounded to 4 decimal places)
  output$sensitivity <- renderText({
    coords_df <- best_coords()
    req(coords_df)
    
    # coords returns a data.frame or vector depending on length
    sens <- if (is.data.frame(coords_df)) {
      coords_df$sensitivity[1]
    } else {
      coords_df["sensitivity"]
    }
    
    req(!is.na(sens))
    # If returned in percent (depends on roc settings, standard is fraction 0-1)
    if (sens > 1) sens <- sens / 100
    sprintf("%.4f", sens)
  })
  
  # Output: Main ROC plot
  output$main_plot <- renderPlot({
    roc_obj <- roc_data()
    req(roc_obj)
    
    # Plot ROC curve with best threshold highlighted using print.thres
    plot(
      roc_obj, 
      col = "#0054AD", 
      lwd = 3, 
      print.auc = TRUE, 
      print.auc.x = 0.5, 
      print.auc.y = 0.4,
      print.thres = "best", 
      print.thres.best.method = "youden",
      print.thres.col = "#dc3545",
      print.thres.pch = 19,
      print.thres.cex = 1.2,
      legacy.axes = TRUE,
      main = paste("ROC Curve for Marker:", toupper(input$marker))
    )
    grid(col = "lightgray", lty = "dotted")
  }, res = 96)
}

shinyApp(ui = ui, server = server)