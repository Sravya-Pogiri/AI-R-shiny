library(shiny)
library(bslib)
library(pROC)

ui <- page_sidebar(
  title = "ROC Curve and Best Threshold Explorer",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Controls",
    selectInput("marker", "Select Biomarker", 
                choices = c("S100B" = "s100b", "NDKA" = "ndka", "Age" = "age"), 
                selected = "s100b"),
    helpText("Select a clinical marker to evaluate against the aSAH outcome.")
  ),
  layout_columns(
    col_widths = c(8, 4),
    card(
      card_header("ROC Curve Visualization"),
      plotOutput("main_plot", height = "450px")
    ),
    card(
      card_header("Performance Metrics"),
      value_box(
        title = "Area Under Curve (AUC)",
        value = textOutput("auc"),
        theme = "primary",
        showcase = bsicons::bs_icon("graph-up-arrow")
      ),
      value_box(
        title = "Sensitivity at Best Threshold (Youden)",
        value = textOutput("sensitivity"),
        theme = "success",
        showcase = bsicons::bs_icon("check2-circle")
      )
    )
  )
)

server <- function(input, output, session) {
  
  data(aSAH, package = "pROC")
  
  # Reactive ROC object based on selected marker
  roc_obj <- reactive({
    req(input$marker)
    pred_col <- aSAH[[input$marker]]
    pROC::roc(aSAH$outcome, pred_col, quiet = TRUE)
  })
  
  # Reactive AUC object
  auc_val <- reactive({
    pROC::auc(roc_obj())
  })
  
  # Reactive best threshold coordinates using Youden index
  best_coords <- reactive({
    pROC::coords(roc_obj(), x = "best", best.method = "youden", ret = c("threshold", "sensitivity", "specificity"), drop = TRUE)
  })
  
  # Text outputs fulfilling exact ID and content requirements
  output$auc <- renderText({
    val <- as.numeric(auc_val())
    round(val, 4)
  })
  
  output$sensitivity <- renderText({
    coords <- best_coords()
    sens <- if (!is.null(coords) && "sensitivity" %in% names(coords)) {
      coords["sensitivity"]
    } else {
      NA_real%
    }
    round(as.numeric(sens), 4)
  })
  
  # Main plot output
  output$main_plot <- renderPlot({
    r <- roc_obj()
    bc <- best_coords()
    
    plot(r, col = "#0054AD", lwd = 3, main = paste("ROC Curve for", toupper(input$marker)))
    
    if (!is.null(bc) && "specificity" %in% names(bc) && "sensitivity" %in% names(bc)) {
      # coords returns specificities and sensitivities; x-axis is 1 - specificity
      spec <- bc["specificity"]
      sens <- bc["sensitivity"]
      
      points(spec, sens, col = "#E74C3C", pch = 19, cex = 1.5)
      text(spec, sens, labels = paste0("Best Thresh (", round(bc["threshold"], 2), ")"), 
           pos = 4, col = "#C0392B", font = 2)
    }
  }, res = 96)
  
}

shinyApp(ui = ui, server = server)