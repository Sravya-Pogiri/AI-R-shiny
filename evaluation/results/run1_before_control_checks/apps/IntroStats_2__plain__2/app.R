library(shiny)
library(bslib)
library(IntroStats)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "bootstrap"),
  navset_pill(
    nav_panel(
      title = "Two proportions",
      layout_sidebar(
        sidebar = sidebar(
          numericInput("r1", "Responders Group 1 (r1):", value = 15),
          numericInput("n1", "Sample Size Group 1 (n1):", value = 50),
          numericInput("r2", "Responders Group 2 (r2):", value = 25),
          numericInput("n2", "Sample Size Group 2 (n2):", value = 50),
          numericInput("conf_level", "Confidence Level:", value = 0.95, min = 0.5, max = 0.99, step = 0.01)
        ),
        card(
          card_header("Results"),
          layout_columns(
            value_box(
              title = "Chi-Square Statistic (with continuity correction)",
              value = textOutput("chisq"),
              theme = "primary"
            ),
            value_box(
              title = "Wilson Score CI Lower Limit (Group 1)",
              value = textOutput("ci_lower"),
              theme = "info"
            )
          )
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  chi_result <- reactive({
    req(input$n1, input$n2, input$r1, input$r2)
    tryCatch({
      res <- chisq.two.p(x1 = input$r1, n1 = input$n1, x2 = input$r2, n2 = input$n2)
      res$statistic
    }, error = function(e) {
      NA
    })
  })
  
  ci_result <- reactive({
    req(input$n1, input$r1, input$conf_level)
    tryCatch({
      res <- ci.p(x = input$r1, n = input$n1, conf.level = input$conf_level, method = "wilson")
      res$lower
    }, error = function(e) {
      NA
    })
  })
  
  output$chisq <- renderText({
    val <- chi_result()
    if (is.na(val)) return("N/A")
    format(round(val, 4), nsmall = 4)
  })
  
  output$ci_lower <- renderText({
    val <- ci_result()
    if (is.na(val)) return("N/A")
    format(round(val, 4), nsmall = 4)
  })
}

shinyApp(ui = ui, server = server)