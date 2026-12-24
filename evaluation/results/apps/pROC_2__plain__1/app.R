library(shiny)
library(bslib)
library(pROC)

ui <- page_fluid(
  theme = bs_theme(version = 5),
  title = "Compare two markers",
  navset_tab(
    nav_panel(
      title = "Compare two markers",
      sidebarLayout(
        sidebarPanel(
          selectInput("marker_a", "Marker A", choices = c("s100b", "ndka", "age"), selected = "s100b"),
          selectInput("marker_b", "Marker B", choices = c("s100b", "ndka", "age"), selected = "ndka"),
          numericInput("conf_level", "Confidence Level", value = 0.95, min = 0.5, max = 0.99, step = 0.01)
        ),
        mainPanel(
          h4("DeLong Test p-value"),
          textOutput("p_value"),
          h4("Marker A AUC Confidence Interval (Lower Limit)"),
          textOutput("ci_lower")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  data("aSAH", package = "pROC")
  
  roc_a <- reactive({
    req(input$marker_a)
    roc(aSAH$outcome, aSAH[[input$marker_a]], quiet = TRUE)
  })
  
  roc_b <- reactive({
    req(input$marker_b)
    roc(aSAH$outcome, aSAH[[input$marker_b]], quiet = TRUE)
  })
  
  output$p_value <- renderText({
    req(roc_a(), roc_b())
    test_res <- roc.test(roc_a(), roc_b(), method = "delong", paired = TRUE, alternative = "two.sided")
    round(test_res$p.value, 4)
  })
  
  output$ci_lower <- renderText({
    req(roc_a(), input$conf_level)
    ci_obj <- ci.auc(roc_a(), conf.level = input$conf_level, method = "delong")
    round(ci_obj[1], 4)
  })
}

shinyApp(ui = ui, server = server)