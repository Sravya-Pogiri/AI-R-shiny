library(shiny)
library(bslib)
library(pROC)

ui <- page_sidebar(
  title = "Compare Two ROC Curves (pROC)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Analysis Settings",
    selectInput("marker_a", "Marker A", choices = c("s100b", "ndka", "age"), selected = "s100b"),
    selectInput("marker_b", "Marker B", choices = c("s100b", "ndka", "age"), selected = "ndka"),
    numericInput("conf_level", "Confidence Level", value = 0.95, min = 0.5, max = 0.99, step = 0.01),
    helpText("Select markers to compare using a paired DeLong test on the aSAH dataset.")
  ),
  navset_card_tab(
    nav_panel(
      "Compare two markers",
      layout_columns(
        col_widths = c(6, 6),
        card(
          card_header("DeLong Test P-Value (Marker A vs B)"),
          card_body(
            div(style = "font-size: 2rem; font-weight: bold; text-align: center; padding: 20px;",
                textOutput("p_value"))
          )
        ),
        card(
          card_header("Marker A AUC Confidence Interval (Lower Limit)"),
          card_body(
            div(style = "font-size: 2rem; font-weight: bold; text-align: center; padding: 20px;",
                textOutput("ci_lower"))
          )
        )
      ),
      card(
        card_header("ROC Curves Plot"),
        card_body(
          plotOutput("roc_plot", height = "450px")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  data(aSAH, package = "pROC")

  reactive_roc_data <- reactive({
    req(input$marker_a, input$marker_b, input$conf_level)
    
    # Ensure selected markers exist in aSAH
    validate(
      need(input$marker_a %in% names(aSAH), "Marker A not found in dataset."),
      need(input$marker_b %in% names(aSAH), "Marker B not found in dataset."),
      need(input$marker_a != input$marker_b, "Please select two different markers for comparison.")
    )

    resp <- aSAH$outcome
    pred_a <- aSAH[[input$marker_a]]
    pred_b <- aSAH[[input$marker_b]]

    # Remove rows with missing values to ensure identical pairing
    complete_idx <- complete.cases(resp, pred_a, pred_b)
    resp <- resp[complete_idx]
    pred_a <- pred_a[complete_idx]
    pred_b <- pred_b[complete_idx]

    roc1 <- pROC::roc(resp, pred_a, quiet = TRUE)
    roc2 <- pROC::roc(resp, pred_b, quiet = TRUE)

    test_res <- pROC::roc.test(roc1, roc2, method = "delong", paired = TRUE, alternative = "two.sided")
    ci_res <- pROC::ci.auc(roc1, conf.level = input$conf_level, method = "delong")

    list(
      roc1 = roc1,
      roc2 = roc2,
      test_res = test_res,
      ci_res = ci_res
    )
  })

  output$p_value <- renderText({
    res <- reactive_roc_data()
    pval <- res$test_res$p.value
    sprintf("%.4f", pval)
  })

  output$ci_lower <- renderText({
    res <- reactive_roc_data()
    lower_val <- res$ci_res[1]
    sprintf("%.4f", lower_val)
  })

  output$roc_plot <- renderPlot({
    res <- reactive_roc_data()
    plot(res$roc1, col = "blue", lwd = 2, main = "ROC Curve Comparison")
    plot(res$roc2, col = "red", lwd = 2, add = TRUE)
    legend("bottomright", 
           legend = c(paste("Marker A:", input$marker_a), paste("Marker B:", input$marker_b)), 
           col = c("blue", "red"), lwd = 2)
  })
}

shinyApp(ui = ui, server = server)