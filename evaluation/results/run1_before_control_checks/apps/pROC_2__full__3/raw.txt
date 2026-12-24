library(shiny)
library(bslib)
library(pROC)

ui <- page_sidebar(
  title = "ROC Curve Comparison (pROC)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Analysis Settings",
    selectInput("marker_a", "Marker A", choices = c("s100b", "ndka", "age"), selected = "s100b"),
    selectInput("marker_b", "Marker B", choices = c("s100b", "ndka", "age"), selected = "ndka"),
    numericInput("conf_level", "Confidence Level", value = 0.95, min = 0.5, max = 0.99, step = 0.01),
    helpText("Select two distinct markers from the aSAH dataset to compare their ROC curves using a paired DeLong test.")
  ),
  navset_card_tab(
    nav_panel("Comparison Results",
      layout_columns(
        col_widths = c(6, 6),
        value_box(
          title = "DeLong Test p-value",
          value = textOutput("p_value"),
          showcase = bsicons::bs_icon("calculator"),
          theme = "primary"
        ),
        value_box(
          title = "Marker A AUC CI (Lower)",
          value = textOutput("ci_lower"),
          showcase = bsicons::bs_icon("graph-up"),
          theme = "info"
        )
      ),
      card(
        card_header("ROC Curve Comparison Plot"),
        plotOutput("roc_plot", height = "450px")
      )
    ),
    nav_panel("Dataset Preview",
      DT::dataTableOutput("data_table")
    )
  )
)

server <- function(input, output, session) {
  
  data(aSAH, package = "pROC")
  
  # Reactive check and construction of ROC objects
  roc_a <- reactive({
    req(input$marker_a)
    pROC::roc(aSAH$outcome, aSAH[[input$marker_a]], quiet = TRUE)
  })
  
  roc_b <- reactive({
    req(input$marker_b)
    pROC::roc(aSAH$outcome, aSAH[[input$marker_b]], quiet = TRUE)
  })
  
  # DeLong test comparison
  test_result <- reactive({
    req(roc_a(), roc_b())
    pROC::roc.test(roc_a(), roc_b(), method = "delong", paired = TRUE)
  })
  
  # Confidence interval for Marker A AUC
  ci_result <- reactive({
    req(roc_a(), input$conf_level)
    pROC::ci.auc(roc_a(), conf.level = input$conf_level, method = "delong")
  })
  
  # Output: p_value (showing only the numeric value rounded to 4 decimal places)
  output$p_value <- renderText({
    res <- test_result()
    req(res$p.value)
    sprintf("%.4f", res$p.value)
  })
  
  # Output: ci_lower (showing only the lower bound rounded to 4 decimal places)
  output$ci_lower <- renderText({
    ci <- ci_result()
    req(ci)
    sprintf("%.4f", ci[1])
  })
  
  # Plotting ROC curves comparing A and B
  output$roc_plot <- renderPlot({
    req(roc_a(), roc_b())
    plot(roc_a(), col = "blue", main = "ROC Curve Comparison (DeLong)")
    plot(roc_b(), col = "red", add = TRUE)
    legend("bottomright", legend = c(paste("Marker A:", input$marker_a), paste("Marker B:", input$marker_b)),
           col = c("blue", "red"), lwd = 2)
  }, res = 96)
  
  # Data Table view
  output$data_table <- DT::renderDataTable({
    DT::datatable(aSAH, options = list(pageLength = 15, scrollX = TRUE))
  })
}

shinyApp(ui, server)