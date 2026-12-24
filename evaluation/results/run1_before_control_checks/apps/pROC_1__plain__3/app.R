library(shiny)
library(bslib)
library(pROC)

data(aSAH, package = "pROC")

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "bootstrap"),
  titlePanel("ROC curve and best threshold"),
  
  layout_sidebar(
    sidebar = sidebar(
      selectInput(
        inputId = "marker",
        label = "Marker:",
        choices = c("s100b", "ndka", "age"),
        selected = "s100b"
      )
    ),
    
    card(
      card_header("ROC Curve Analysis"),
      plotOutput("main_plot", height = "400px"),
      layout_column_wrap(
        width = 1/2,
        value_box(
          title = "AUC",
          value = textOutput("auc"),
          theme = "primary"
        ),
        value_box(
          title = "Sensitivity (Youden)",
          value = textOutput("sensitivity"),
          theme = "info"
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  roc_data <- reactive({
    req(input$marker)
    formula <- as.formula(paste("outcome ~", input$marker))
    roc(formula, data = aSAH, quiet = TRUE)
  })
  
  best_coords <- reactive({
    r <- roc_data()
    coords(r, "best", best.method = "youden", ret = c("threshold", "specificity", "sensitivity"), transpose = FALSE)
  })
  
  output$auc <- renderText({
    r <- roc_data()
    val <- as.numeric(auc(r))
    sprintf("%.4f", val)
  })
  
  output$sensitivity <- renderText({
    bc <- best_coords()
    val <- as.numeric(bc["sensitivity"])
    sprintf("%.4f", val)
  })
  
  output$main_plot <- renderPlot({
    r <- roc_data()
    bc <- best_coords()
    
    plot(r, print.auc = FALSE, main = paste("ROC Curve for", input$marker))
    
    # Youden best threshold point (specificity -> 1 - specificity for x-axis in pROC plot)
    spec <- as.numeric(bc["specificity"])
    sens <- as.numeric(bc["sensitivity"])
    points(1 - spec, sens, col = "red", pch = 19, cex = 1.5)
    legend("bottomright", legend = paste("Best threshold:", round(as.numeric(bc["threshold"]), 3)),
           col = "red", pch = 19, bty = "n")
  })
}

shinyApp(ui = ui, server = server)