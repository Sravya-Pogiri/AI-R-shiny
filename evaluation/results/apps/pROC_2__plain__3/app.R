library(shiny)
library(bslib)
library(pROC)

data(aSAH)

ui <- page_fluid(
  theme = bs_theme(version = 5),
  title = "Compare two markers",
  layout_sidebar(
    sidebar = sidebar(
      selectInput("marker_a", "Marker A", choices = c("s100b", "ndka", "age"), selected = "s100b"),
      selectInput("marker_b", "Marker B", choices = c("s100b", "ndka", "age"), selected = "ndka"),
      numericInput("conf_level", "Confidence Level", value = 0.95, min = 0.5, max = 0.99, step = 0.01)
    ),
    navset_pill(
      nav_panel(
        "Compare two markers",
        card(
          card_header("DeLong Test P-value"),
          textOutput("p_value")
        ),
        card(
          card_header("Marker A AUC Lower CI Limit"),
          textOutput("ci_lower")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  roc_a <- reactive({
    roc(aSAH$outcome, aSAH[[input$marker_a]], quiet = TRUE)
  })
  
  roc_b <- reactive({
    roc(aSAH$outcome, aSAH[[input$marker_b]], quiet = TRUE)
  })
  
  output$p_value <- renderText({
    req(input$marker_a, input$marker_b)
    if (input$marker_a == input$marker_b) {
      return("1.0000")
    }
    test <- roc.test(roc_a(), roc_b(), method = "delong", paired = TRUE, alternative = "two.sided")
    round(test$p.value, 4)
  })
  
  output$ci_lower <- renderText({
    req(input$marker_a, input$conf_level)
    ci_res <- ci.auc(roc_a(), conf.level = input$conf_level, method = "delong")
    round(ci_res[1], 4)
  })
  
}

shinyApp(ui, server)