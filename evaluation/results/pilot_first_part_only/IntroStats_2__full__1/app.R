library(shiny)
library(bslib)
library(IntroStats)

ui <- page_sidebar(
  title = "Two Proportions Comparison",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Input Parameters",
    numericInput("r1", "Responders Group 1 (r1):", value = 15, min = 0, step = 1),
    numericInput("n1", "Sample Size Group 1 (n1):", value = 50, min = 1, step = 1),
    numericInput("r2", "Responders Group 2 (r2):", value = 25, min = 0, step = 1),
    numericInput("n2", "Sample Size Group 2 (n2):", value = 50, min = 1, step = 1),
    numericInput("conf_level", "Confidence Level:", value = 0.95, min = 0.50, max = 0.99, step = 0.01)
  ),
  layout_columns(
    col_widths = c(6, 6),
    card(
      card_header("Chi-Square Statistic"),
      card_body(
        p("Chi-square test statistic with continuity correction comparing the two proportions:"),
        h3(textOutput("chisq", container = span))
      )
    ),
    card(
      card_header("Wilson Score CI (Group 1)"),
      card_body(
        p("Lower limit of the Wilson Score confidence interval for the group 1 proportion:"),
        h3(textOutput("ci_lower", container = span))
      )
    )
  )
)

server <- function(input, output, session) {
  
  analysis_result <- reactive({
    req(input$r1, input$n1, input$r2, input$n2, input$conf_level)
    validate(
      need(input$n1 > 0, "Sample size n1 must be greater than 0."),
      need(input$n2 > 0, "Sample size n2 must be greater than 0."),
      need(input$r1 <= input$n1, "Responders r1 cannot exceed sample size n1."),
      need(input$r2 <= input$n2, "Responders r2 cannot exceed sample size n2."),
      need(input$r1 >= 0 && input$r2 >= 0, "Responders cannot be negative."),
      need(input$conf_level > 0 && input$conf_level < 1, "Confidence level must be between 0 and 1.")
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
  
  wilson_ci_group1 <- reactive({
    req(input$r1, input$n1, input$conf_level)
    validate(
      need(input$n1 > 0, "Sample size n1 must be greater than 0."),
      need(input$r1 <= input$n1, "Responders r1 cannot exceed sample size n1."),
      need(input$r1 >= 0, "Responders cannot be negative.")
    )
    
    IntroStats::ci.p(
      r = input$r1,
      n = input$n1,
      conflev = input$conf_level,
      method = "Wilson Score"
    )
  })
  
  output$chisq <- renderText({
    res <- analysis_result()
    req(res$chisq)
    sprintf("%.4f", as.numeric(res$chisq))
  })
  
  output$ci_lower <- renderText({
    ci <- wilson_ci_group1()
    req(ci)
    sprintf("%.4f", ci[1])
  })
}

shinyApp(ui = ui, server = server)