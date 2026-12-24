library(shiny)
library(bslib)
library(pROC)

ui <- page_sidebar(
  title = "ROC Curve and Best Threshold Analysis (pROC)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Controls",
    selectInput("marker", "Select Biomarker:", 
                choices = c("S100B" = "s100b", "NDKA" = "ndka", "Age" = "age"), 
                selected = "s100b"),
    helpText("Select a clinical marker from the aSAH dataset to evaluate against the neurological outcome.")
  ),
  layout_columns(
    col_widths = c(8, 4),
    card(
      card_header("ROC Curve"),
      full_screen = TRUE,
      plotOutput("main_plot", height = "450px")
    ),
    card(
      card_header("Model Performance Summary"),
      value_box(
        title = "Area Under Curve (AUC)",
        value = textOutput("auc"),
        showcase = bsicons::bs_icon("graph-up"),
        theme = "primary"
      ),
      value_box(
        title = "Sensitivity at Best Threshold (Youden)",
        value = textOutput("sensitivity"),
        showcase = bsicons::bs_icon("check-circle"),
        theme = "success"
      )
    )
  )
)

server <- function(input, output, session) {
  
  data(aSAH, package = "pROC")
  
  # Reactive ROC computation using pROC::roc
  roc_obj <- reactive({
    req(input$marker)
    # Build formula dynamically: outcome ~ marker
    form <- as.formula(paste("outcome ~", input$marker))
    pROC::roc(form, data = aSAH, quiet = TRUE, auc = TRUE)
  })
  
  # Reactive AUC calculation using pROC::auc
  auc_val <- reactive({
    obj <- roc_obj()
    as.numeric(pROC::auc(obj))
  })
  
  # Reactive coords calculation using pROC::coords for best Youden threshold
  best_coords <- reactive({
    obj <- roc_obj()
    pROC::coords(obj, x = "best", best.method = "youden", ret = c("threshold", "sensitivity", "specificity"), drop = TRUE)
  })
  
  # Render ROC plot
  output$main_plot <- renderPlot({
    obj <- roc_obj()
    bc <- best_coords()
    
    plot(obj, main = paste("ROC Curve for", toupper(input$marker)), 
         col = "#0054AD", lwd = 3, legacy.axes = TRUE)
    
    # Highlight best threshold on plot if coordinates are successfully retrieved
    if (!is.null(bc) && length(bc) >= 3) {
      # coords returns specificity and sensitivity; FPR = 1 - specificity
      points(1 - bc["specificity"], bc["sensitivity"], col = "red", pch = 19, cex = 1.5)
      text(1 - bc["specificity"], bc["sensitivity"], 
           labels = sprintf("  Best Threshold (%.2f)", bc["threshold"]), 
           pos = 4, col = "red", font = 2)
    }
  }, res = 96)
  
  # Output AUC rounded to 4 decimal places, no extra text
  output$auc <- renderText({
    val <- auc_val()
    req(!is.null(val))
    sprintf("%.4f", val)
  })
  
  # Output Sensitivity at best threshold rounded to 4 decimal places, no extra text
  output$sensitivity <- renderText({
    bc <- best_coords()
    req(!is.null(bc))
    sens <- if ("sensitivity" %in% names(bc)) bc["sensitivity"] else bc[2]
    sprintf("%.4f", as.numeric(sens))
  })
}

shinyApp(ui, server)