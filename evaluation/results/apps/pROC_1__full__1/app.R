library(shiny)
library(bslib)
library(pROC)

ui <- page_sidebar(
  title = "ROC Curve and Best Threshold Explorer",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Controls",
    selectInput("marker", "Marker", choices = c("s100b", "ndka", "age"), selected = "s100b"),
    helpText("Select a clinical marker from the aSAH dataset to compute the ROC curve, AUC, and optimal Youden threshold.")
  ),
  layout_columns(
    col_widths = c(12),
    card(
      card_header("ROC Curve Plot"),
      plotOutput("main_plot", height = "450px")
    )
  ),
  layout_columns(
    col_widths = c(6, 6),
    value_box(
      title = "Area Under Curve (AUC)",
      value = textOutput("auc"),
      showcase = bsicons::bs_icon("graph-up"),
      theme = "primary"
    ),
    value_box(
      title = "Sensitivity at Best Threshold (Youden)",
      value = textOutput("sensitivity"),
      showcase = bsicons::bs_icon("check2-circle"),
      theme = "success"
    )
  )
)

server <- function(input, output, session) {
  
  data(aSAH, package = "pROC")
  
  roc_obj <- reactive({
    req(input$marker)
    validate(
      need(input$marker %in% names(aSAH), "Selected marker not found in dataset.")
    )
    
    response_vec <- aSAH$outcome
    predictor_vec <- aSAH[[input$marker]]
    
    pROC::roc(response = response_vec, predictor = predictor_vec, quiet = TRUE)
  })
  
  auc_val <- reactive({
    r <- roc_obj()
    req(r)
    pROC::auc(r)
  })
  
  best_coords <- reactive({
    r <- roc_obj()
    req(r)
    pROC::coords(r, "best", best.method = "youden", ret = c("threshold", "sensitivity", "specificity"), transpose = FALSE)
  })
  
  output$main_plot <- renderPlot({
    r <- roc_obj()
    req(r)
    
    bc <- best_coords()
    
    plot(r, print.auc = TRUE, col = "#0054AD", lwd = 2, main = paste("ROC Curve for", input$marker))
    
    if (!is.null(bc) && nrow(bc) > 0) {
      points(bc$specificity, bc$sensitivity, col = "red", pch = 19, cex = 1.5)
      legend("bottomright", legend = c("ROC Curve", "Best Youden Threshold"), col = c("#0054AD", "red"), lwd = c(2, NA), pch = c(NA, 19))
    }
  }, res = 96)
  
  output$auc <- renderText({
    val <- auc_val()
    req(val)
    sprintf("%.4f", as.numeric(val))
  })
  
  output$sensitivity <- renderText({
    bc <- best_coords()
    req(bc)
    sens <- bc$sensitivity[1]
    if (length(sens) == 0 || is.na(sens)) return("N/A")
    sprintf("%.4f", sens)
  })
}

shinyApp(ui, server)