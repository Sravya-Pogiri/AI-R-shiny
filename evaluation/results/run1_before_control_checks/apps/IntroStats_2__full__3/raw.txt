library(shiny)
library(bslib)
library(IntroStats)

ui <- page_sidebar(
  title = "Two Proportions Comparison",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Input Parameters",
    numericInput("r1", "Responders Group 1 (r1):", value = 15),
    numericInput("n1", "Sample Size Group 1 (n1):", value = 50),
    numericInput("r2", "Responders Group 2 (r2):", value = 25),
    numericInput("n2", "Sample Size Group 2 (n2):", value = 50),
    numericInput("conf_level", "Confidence Level:", value = 0.95, min = 0.5, max = 0.99, step = 0.01)
  ),
  navset_card_tab(
    nav_panel(
      "Two proportions",
      card(
        card_header("Chi-Square Test Statistic"),
        card_body(
          textOutput("chisq")
        )
      ),
      card(
        card_header("Wilson Score CI Lower Limit (Group 1)"),
        card_body(
          textOutput("ci_lower")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  chi_result <- reactive({
    req(input$r1, input$n1, input$r2, input$n2, input$conf_level)
    validate(
      need(input$n1 > 0, "n1 must be greater than 0"),
      need(input$n2 > 0, "n2 must be greater than 0"),
      need(input$r1 >= 0 && input$r1 <= input$n1, "r1 must be between 0 and n1"),
      need(input$r2 >= 0 && input$r2 <= input$n2, "r2 must be between 0 and n2")
    )
    IntroStats::chisq.two.p(
      r1 = input$r1, 
      n1 = input$n1, 
      r2 = input$r2, 
      n2 = input$n2, 
      correct = TRUE, 
      alpha = 1 - input$conf_level, 
      conflev = input$conf_level
    )
  })
  
  wilson_result <- reactive({
    req(input$r1, input$n1, input$conf_level)
    validate(
      need(input$n1 > 0, "n1 must be greater than 0"),
      need(input$r1 >= 0 && input$r1 <= input$n1, "r1 must be between 0 and n1")
    )
    IntroStats::ci.p(
      r = input$r1, 
      n = input$n1, 
      conflev = input$conf_level, 
      method = "Wilson Score"
    )
  })
  
  output$chisq <- renderText({
    res <- chi_result()
    req(res$chisq)
    sprintf("%.4f", as.numeric(res$chisq))
  })
  
  output$ci_lower <- renderText({
    res_ci <- wilson_result()
    req(res_ci)
    sprintf("%.4f", as.numeric(res_ci[1]))
  })
}

shinyApp(ui = ui, server = server)