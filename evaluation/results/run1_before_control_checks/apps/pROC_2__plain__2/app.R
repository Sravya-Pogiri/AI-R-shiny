library(shiny)
library(bslib)
library(pROC)

data(aSAH)

ui <- page_fluid(
  theme = bs_theme(version = 5),
  titlePanel("Compare two markers"),
  sidebarLayout(
    sidebarPanel(
      selectInput("marker_a", "Marker A", choices = c("s100b", "ndka", "age"), selected = "s100b"),
      selectInput("marker_b", "Marker B", choices = c("s100b", "ndka", "age"), selected = "ndka"),
      numericInput("conf_level", "Confidence Level", value = 0.95, min = 0.5, max = 0.99, step = 0.01)
    ),
    mainPanel(
      navset_card_tab(
        nav_panel(
          "Compare two markers",
          layout_columns(
            card(
              card_header("DeLong Test P-Value"),
              textOutput("p_value")
            ),
            card(
              card_header("Marker A CI Lower Limit (AUC)"),
              textOutput("ci_lower")
            )
          )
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
  
  test_res <- reactive({
    roc.test(roc_a(), roc_b(), method = "delong")
  })
  
  ci_res <- reactive({
    ci.auc(roc_a(), conf.level = input$conf_level)
  })
  
  output$p_value <- renderText({
    pval <- test_res()$p.value
    round(pval, 4)
  })
  
  output$ci_lower <- renderText({
    lower <- ci_res()[1]
    round(lower, 4)
  })
}

shinyApp(ui = ui, server = server)