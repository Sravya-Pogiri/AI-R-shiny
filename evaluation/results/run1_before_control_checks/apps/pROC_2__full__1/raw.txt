library(shiny)
library(bslib)
library(pROC)

ui <- page_sidebar(
  title = "ROC Curve Comparison (pROC)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Analysis Controls",
    selectInput("marker_a", "Marker A", choices = c("s100b", "ndka", "age"), selected = "s100b"),
    selectInput("marker_b", "Marker B", choices = c("s100b", "ndka", "age"), selected = "ndka"),
    numericInput("conf_level", "Confidence Level", value = 0.95, min = 0.5, max = 0.99, step = 0.01),
    helpText("Select two distinct markers to compare using a paired DeLong test.")
  ),
  layout_columns(
    col_widths = 12,
    card(
      card_header("Comparison Results"),
      layout_column_wrap(
        width = "250px",
        value_box(
          title = "DeLong Test p-value",
          value = textOutput("p_value"),
          theme = "primary"
        ),
        value_box(
          title = "Marker A AUC CI Lower Bound",
          value = textOutput("ci_lower"),
          theme = "info"
        )
      )
    )
  ),
  card(
    card_header("ROC Curves Visualization"),
    plotOutput("roc_plot", height = "450px")
  )
)

server <- function(input, output, session) {
  
  data(aSAH, package = "pROC")
  
  roc_a <- reactive({
    req(input$marker_a)
    pred_col <- aSAH[[input$marker_a]]
    pROC::roc(aSAH$outcome, pred_col, quiet = TRUE)
  })
  
  roc_b <- reactive({
    req(input$marker_b)
    pred_col <- aSAH[[input$marker_b]]
    pROC::roc(aSAH$outcome, pred_col, quiet = TRUE)
  })
  
  test_result <- reactive({
    req(roc_a(), roc_b())
    pROC::roc.test(roc_a(), roc_b(), method = "delong", paired = TRUE, alternative = "two.sided")
  })
  
  auc_ci_a <- reactive({
    req(roc_a(), input$conf_level)
    pROC::ci.auc(roc_a(), conf.level = input$conf_level, method = "delong")
  })
  
  output$p_value <- renderText({
    res <- test_result()
    req(res$p.value)
    round(res$p.value, 4)
  })
  
  output$ci_lower <- renderText({
    ci_vals <- auc_ci_a()
    req(length(ci_vals) >= 1)
    round(ci_vals[1], 4)
  })
  
  output$roc_plot <- renderPlot({
    req(roc_a(), roc_b())
    plot(roc_a(), col = "#0054AD", lwd = 2, main = "ROC Curves Comparison")
    plot(roc_b(), col = "#28a745", lwd = 2, add = TRUE)
    legend("bottomright", 
           legend = c(paste("Marker A:", input$marker_a), paste("Marker B:", input$marker_b)),
           col = c("#0054AD", "#28a745"), lwd = 2)
  }, res = 96)
  
}

shinyApp(ui = ui, server = server)