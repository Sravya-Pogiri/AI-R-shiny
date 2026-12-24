library(shiny)
library(bslib)
library(pROC)

ui <- page_sidebar(
  title = "ROC Curve and Best Threshold Analyzer",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Controls",
    selectInput("marker", "Marker", choices = c("s100b", "ndka", "age"), selected = "s100b"),
    helpText("Select a clinical biomarker from the aSAH dataset to evaluate its diagnostic performance via ROC analysis.")
  ),
  layout_columns(
    col_widths = c(8, 4),
    card(
      card_header("ROC Curve Visualization"),
      full_screen = TRUE,
      plotOutput("main_plot", height = "450px")
    ),
    card(
      card_header("Performance Metrics"),
      value_box(
        title = "Area Under Curve (AUC)",
        value = textOutput("auc"),
        showcase = bsicons::bs_icon("graph-up"),
        theme = "primary"
      ),
      value_box(
        title = "Sensitivity at Best Threshold",
        value = textOutput("sensitivity"),
        showcase = bsicons::bs_icon("check2-circle"),
        theme = "success"
      )
    )
  )
)

server <- function(input, output, session) {
  
  data(aSAH, package = "pROC")
  
  roc_obj <- reactive({
    req(input$marker)
    response <- aSAH$outcome
    predictor <- aSAH[[input$marker]]
    
    valid_idx <- complete.cases(response, predictor)
    pROC::roc(response[valid_idx], predictor[valid_idx], quiet = TRUE)
  })
  
  auc_val <- reactive({
    roc_res <- roc_obj()
    req(roc_res)
    val <- pROC::auc(roc_res)
    as.numeric(val)
  })
  
  best_coords <- reactive({
    roc_res <- roc_obj()
    req(roc_res)
    pROC::coords(roc_res, "best", best.method = "youden", ret = c("threshold", "sensitivity", "specificity"), drop = TRUE)
  })
  
  output$auc <- renderText({
    val <- auc_val()
    req(val)
    round(val, 4)
  })
  
  output$sensitivity <- renderText({
    bc <- best_coords()
    req(bc)
    sens <- if ("sensitivity" %in% names(bc)) bc["sensitivity"] else bc[2]
    round(as.numeric(sens), 4)
  })
  
  output$main_plot <- renderPlot({
    roc_res <- roc_obj()
    req(roc_res)
    bc <- best_coords()
    
    plot(roc_res, col = "#0054AD", lwd = 3, main = paste("ROC Curve for", input$marker))
    
    if (!is.null(bc)) {
      spec <- if ("specificity" %in% names(bc)) bc["specificity"] else bc[3]
      sens <- if ("sensitivity" %in% names(bc)) bc["sensitivity"] else bc[2]
      
      opt_x <- 1 - spec
      opt_y <- sens
      points(opt_x, opt_y, col = "#E74C3C", pch = 19, cex = 1.5)
      text(opt_x, opt_y, labels = sprintf(" Best (Se=%.2f, Sp=%.2f)", sens, spec), pos = 4, col = "#C0392B")
    }
  }, res = 96)
  
}

shinyApp(ui, server)