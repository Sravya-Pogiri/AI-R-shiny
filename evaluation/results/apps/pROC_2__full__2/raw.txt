library(shiny)
library(bslib)
library(pROC)

ui <- page_sidebar(
  title = "ROC Curve Comparison (pROC)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Controls",
    selectInput("marker_a", "Marker A", choices = c("s100b", "ndka", "age"), selected = "s100b"),
    selectInput("marker_b", "Marker B", choices = c("s100b", "ndka", "age"), selected = "ndka"),
    numericInput("conf_level", "Confidence Level", value = 0.95, min = 0.5, max = 0.99, step = 0.01),
    helpText("Select two distinct markers to compare using the aSAH dataset.")
  ),
  navset_card_tab(
    nav_panel(
      "Compare two markers",
      layout_columns(
        col_widths = c(6, 6),
        card(
          card_header("ROC Curve Comparison Plot"),
          plotOutput("roc_plot", height = "400px")
        ),
        card(
          card_header("Statistical Results"),
          p(strong("DeLong Test P-Value:")),
          verbatimTextOutput("p_value"),
          p(strong("Marker A AUC Confidence Interval (Lower Limit):")),
          verbatimTextOutput("ci_lower")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  data(aSAH, package = "pROC")
  
  # Reactive validation and data preparation
  selected_data <- reactive({
    req(input$marker_a, input$marker_b)
    validate(
      need(input$marker_a != input$marker_b, "Please select two different markers for comparison.")
    )
    
    resp <- aSAH$outcome
    pred_a <- aSAH[[input$marker_a]]
    pred_b <- aSAH[[input$marker_b]]
    
    list(resp = resp, pred_a = pred_a, pred_b = pred_b)
  })
  
  # Build ROC curve for Marker A
  roc_a <- reactive({
    d <- selected_data()
    pROC::roc(d$resp, d$pred_a, quiet = TRUE)
  })
  
  # Build ROC curve for Marker B
  roc_b <- reactive({
    d <- selected_data()
    pROC::roc(d$resp, d$pred_b, quiet = TRUE)
  })
  
  # Perform roc.test (DeLong test)
  test_result <- reactive({
    ra <- roc_a()
    rb <- roc_b()
    pROC::roc.test(ra, rb, method = "delong")
  })
  
  # Compute confidence interval for Marker A AUC
  ci_result <- reactive({
    ra <- roc_a()
    conf <- isolate(input$conf_level)
    pROC::ci.auc(ra, conf.level = conf, method = "delong")
  })
  
  # Render plot comparing the two ROC curves
  output$roc_plot <- renderPlot({
    ra <- roc_a()
    rb <- roc_b()
    
    plot(ra, col = "#0054AD", lwd = 2, main = "ROC Curves Comparison")
    plot(rb, col = "#D9534F", lwd = 2, add = TRUE)
    legend("bottomright", 
           legend = c(paste("Marker A:", input$marker_a), paste("Marker B:", input$marker_b)),
           col = c("#0054AD", "#D9534F"), lwd = 2)
  }, res = 96)
  
  # Render p-value strictly as a number rounded to 4 decimal places
  output$p_value <- renderText({
    res <- test_result()
    pval <- res$p.value
    formatC(pval, format = "f", digits = 4)
  })
  
  # Render lower CI limit strictly as a number rounded to 4 decimal places
  output$ci_lower <- renderText({
    ci_obj <- ci_result()
    lower_val <- ci_obj[1]
    formatC(lower_val, format = "f", digits = 4)
  })
}

shinyApp(ui = ui, server = server)