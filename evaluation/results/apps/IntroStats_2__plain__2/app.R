library(shiny)
library(bslib)
library(IntroStats)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "flatly"),
  titlePanel("Two Proportions Analysis"),
  
  navset_pill(
    nav_panel(
      title = "Two proportions",
      sidebarLayout(
        sidebarPanel(
          numericInput("r1", "Responders Group 1 (r1):", value = 15),
          numericInput("n1", "Sample Size Group 1 (n1):", value = 50),
          numericInput("r2", "Responders Group 2 (r2):", value = 25),
          numericInput("n2", "Sample Size Group 2 (n2):", value = 50),
          numericInput("conf_level", "Confidence Level:", value = 0.95, min = 0.5, max = 0.99, step = 0.01)
        ),
        mainPanel(
          card(
            card_header("Chi-Square Statistic (with continuity correction)"),
            card_body(
              textOutput("chisq")
            )
          ),
          card(
            card_header("Group 1 Proportion - Wilson Score CI (Lower Limit)"),
            card_body(
              textOutput("ci_lower")
            )
          )
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  chisq_res <- reactive({
    req(input$n1, input$n2, input$r1, input$r2)
    tryCatch({
      res <- chisq.two.p(input$r1, input$n1, input$r2, input$n2)
      res$statistic
    }, error = function(e) {
      NA
    })
  })
  
  ci_lower_res <- reactive({
    req(input$n1, input$r1, input$conf_level)
    tryCatch({
      res <- ci.p(input$r1, input$n1, conf.level = input$conf_level, method = "wilson")
      res$lower
    }, error = function(e) {
      NA
    })
  })
  
  output$chisq <- renderText({
    val <- chisq_res()
    if (is.na(val)) "NA" else round(val, 4)
  })
  
  output$ci_lower <- renderText({
    val <- ci_lower_res()
    if (is.na(val)) "NA" else round(val, 4)
  })
}

shinyApp(ui = ui, server = server)