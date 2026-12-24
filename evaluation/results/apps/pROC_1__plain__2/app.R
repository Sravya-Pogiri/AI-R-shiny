library(shiny)
library(bslib)
library(pROC)

data(aSAH)

ui <- page_fluid(
  theme = bs_theme(version = 5, bootswatch = "cosmo"),
  titlePanel("ROC curve and best threshold"),
  layout_sidebar(
    sidebar = sidebar(
      selectInput(
        inputId = "marker",
        label = "Select Marker:",
        choices = c("s100b", "ndka", "age"),
        selected = "s100b"
      )
    ),
    card(
      card_header("ROC Curve Plot"),
      plotOutput("main_plot")
    ),
    layout_column_wrap(
      width = 1/2,
      card(
        card_header("AUC"),
        card_body(
          h3(textOutput("auc", container = span))
        )
      ),
      card(
        card_header("Sensitivity (Youden)"),
        card_body(
          h3(textOutput("sensitivity", container = span))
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
    coords(r, "best", ret = c("sensitivity", "specificity", "threshold"), 
           best.method = "youden", transpose = FALSE)
  })
  
  output$auc <- renderText({
    r <- roc_data()
    val <- auc(r)
    round(as.numeric(val), 4)
  })
  
  output$sensitivity <- renderText({
    c_df <- best_coords()
    val <- c_df$sensitivity[1]
    round(as.numeric(val), 4)
  })
  
  output$main_plot <- renderPlot({
    r <- roc_data()
    c_df <- best_coords()
    
    plot(r, col = "#2c3e50", lwd = 2, main = paste("ROC Curve for", toupper(input$marker)))
    
    if (nrow(c_df) > 0) {
      points(c_df$specificity[1], c_df$sensitivity[1], 
             col = "#e74c3c", pch = 19, cex = 1.5)
      legend("bottomright", 
             legend = paste0("Best Threshold (Youden)\nSens: ", round(c_df$sensitivity[1], 3), 
                             "\nSpec: ", round(c_df$specificity[1], 3)),
             col = "#e74c3c", pch = 19, bg = "white")
    }
  })
}

shinyApp(ui = ui, server = server)