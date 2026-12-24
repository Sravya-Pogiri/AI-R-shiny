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
    helpText("Select markers to compare using DeLong's test on the aSAH dataset.")
  ),
  navset_card_tab(
    nav_panel(
      "Compare two markers",
      layout_columns(
        col_widths = c(6, 6),
        card(
          card_header("DeLong Test p-value"),
          card_body(
            div(style = "font-size: 28px; font-weight: bold; text-align: center; padding: 20px;",
                textOutput("p_value"))
          )
        ),
        card(
          card_header("Marker A AUC Confidence Interval (Lower Bound)"),
          card_body(
            div(style = "font-size: 28px; font-weight: bold; text-align: center; padding: 20px;",
                textOutput("ci_lower"))
          )
        )
      ),
      card(
        card_header("ROC Curves Plot"),
        card_body(
          plotOutput("roc_plot", height = "400px")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  data(aSAH, package = "pROC")
  
  roc_a <- reactive({
    req(input$marker_a)
    response_vec <- aSAH$outcome
    predictor_vec <- aSAH[[input$marker_a]]
    pROC::roc(response = response_vec, predictor = predictor_vec, quiet = TRUE)
  })
  
  roc_b <- reactive({
    req(input$marker_b)
    response_vec <- aSAH$outcome
    predictor_vec <- aSAH[[input$marker_b]]
    pROC::roc(response = response_vec, predictor = predictor_vec, quiet = TRUE)
  })
  
  test_result <- reactive({
    r_a <- roc_a()
    r_b <- roc_b()
    req(r_a, r_b)
    pROC::roc.test(r_a, r_b, method = "delong", alternative = "two.sided")
  })
  
  ci_a_result <- reactive({
    r_a <- roc_a()
    req(r_a, input$conf_level)
    pROC::ci.auc(r_a, conf.level = input$conf_level, method = "delong")
  })
  
  output$p_value <- renderText({
    res <- test_result()
    req(res$p.value)
    round(res$p.value, 4)
  })
  
  output$ci_lower <- renderText({
    ci_res <- ci_a_result()
    req(ci_res)
    round(ci_res[1], 4)
  })
  
  output$roc_plot <- renderPlot({
    r_a <- roc_a()
    r_b <- roc_b()
    req(r_a, r_b)
    plot(r_a, col = "blue", main = "ROC Curves Comparison")
    plot(r_b, col = "red", add = TRUE)
    legend("bottomright", legend = c(paste("Marker A:", input$marker_a), paste("Marker B:", input$marker_b)),
           col = c("blue", "red"), lwd = 2)
  }, res = 96)
  
}

shinyApp(ui = ui, server = server)