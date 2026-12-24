library(shiny)
library(bslib)
library(pROC)

ui <- page_sidebar(
  title = "Compare Two ROC Curves (pROC)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Model Settings",
    selectInput("marker_a", "Marker A", choices = c("s100b", "ndka", "age"), selected = "s100b"),
    selectInput("marker_b", "Marker B", choices = c("s100b", "ndka", "age"), selected = "ndka"),
    numericInput("conf_level", "Confidence Level", value = 0.95, min = 0.5, max = 0.99, step = 0.01),
    helpText("Select two distinct markers to compare their ROC curves using a paired DeLong test.")
  ),
  layout_columns(
    col_widths = c(6, 6),
    card(
      card_header("ROC Curves Comparison"),
      plotOutput("roc_plot", height = "400px")
    ),
    card(
      card_header("Test Statistics & Metrics"),
      layout_columns(
        col_widths = c(6, 6),
        value_box(
          title = "DeLong Test p-value",
          value = textOutput("p_value"),
          showcase = bsicons::bs_icon("graph-up"),
          theme = "primary"
        ),
        value_box(
          title = "Marker A AUC CI Lower",
          value = textOutput("ci_lower"),
          showcase = bsicons::bs_icon("shield-check"),
          theme = "info"
        )
      ),
      card_footer("Values update automatically based on sidebar selections.")
    )
  )
)

server <- function(input, output, session) {
  
  data(aSAH, package = "pROC")
  
  roc_data <- reactive({
    req(input$marker_a, input$marker_b)
    validate(
      need(input$marker_a != input$marker_b, "Please select two different markers for comparison.")
    )
    
    resp <- aSAH$outcome
    pred_a <- aSAH[[input$marker_a]]
    pred_b <- aSAH[[input$marker_b]]
    
    roc_a <- pROC::roc(resp, pred_a, quiet = TRUE)
    roc_b <- pROC::roc(resp, pred_b, quiet = TRUE)
    
    list(roc_a = roc_a, roc_b = roc_b)
  })
  
  test_result <- reactive({
    r <- roc_data()
    pROC::roc.test(r$roc_a, r$roc_b, method = "delong", paired = TRUE, alternative = "two.sided")
  })
  
  auc_ci_a <- reactive({
    r <- roc_data()
    pROC::ci.auc(r$roc_a, conf.level = input$conf_level, method = "delong")
  })
  
  output$roc_plot <- renderPlot({
    r <- roc_data()
    plot(r$roc_a, col = "#0054AD", lwd = 2, main = "ROC Curves Comparison")
    plot(r$roc_b, col = "#28a745", lwd = 2, add = TRUE)
    legend("bottomright", legend = c(paste("Marker A:", input$marker_a), paste("Marker B:", input$marker_b)),
           col = c("#0054AD", "#28a745"), lwd = 2)
  }, res = 96)
  
  output$p_value <- renderText({
    res <- test_result()
    sprintf("%.4f", res$p.value)
  })
  
  output$ci_lower <- renderText({
    ci_vals <- auc_ci_a()
    sprintf("%.4f", ci_vals[1])
  })
}

shinyApp(ui, server)