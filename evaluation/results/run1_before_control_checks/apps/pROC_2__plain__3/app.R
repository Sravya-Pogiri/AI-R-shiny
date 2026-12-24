library(shiny)
library(bslib)
library(pROC)

data(aSAH)

ui <- page_fluid(
  theme = bs_theme(version = 5),
  title = "Compare two markers",
  navset_pill(
    nav_panel(
      title = "Compare two markers",
      layout_sidebar(
        sidebar = sidebar(
          selectInput("marker_a", "Marker A", choices = c("s100b", "ndka", "age"), selected = "s100b"),
          selectInput("marker_b", "Marker B", choices = c("s100b", "ndka", "age"), selected = "ndka"),
          numericInput("conf_level", "Confidence Level", value = 0.95, min = 0.5, max = 0.99, step = 0.01)
        ),
        card(
          card_header("DeLong Test p-value"),
          textOutput("p_value")
        ),
        card(
          card_header("Marker A AUC CI (Lower Limit)"),
          textOutput("ci_lower")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  roc_a <- reactive({
    req(input$marker_a)
    roc(aSAH$outcome, aSAH[[input$marker_a]], quiet = TRUE)
  })
  
  roc_b <- reactive({
    req(input$marker_b)
    roc(aSAH$outcome, aSAH[[input$marker_b]], quiet = TRUE)
  })
  
  test_result <- reactive({
    roc.test(roc_a(), roc_b(), method = "delong", paired = TRUE, alternative = "two.sided")
  })
  
  ci_a <- reactive({
    req(input$conf_level)
    ci.auc(roc_a(), conf.level = input$conf_level, method = "delong")
  })
  
  output$p_value <- renderText({
    pval <- test_result()$p.value
    round(pval, 4)
  })
  
  output$ci_lower <- renderText({
    ci_vals <- ci_a()
    round(ci_vals[1], 4)
  })
}

shinyApp(ui = ui, server = server)