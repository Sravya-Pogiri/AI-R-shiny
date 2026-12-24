library(shiny)
library(bslib)
library(IntroStats)

ui <- page_sidebar(
  title = "Two Proportions Analysis",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Group Parameters",
    numericInput("r1", "Responders Group 1 (r1):", value = 15, min = 0, step = 1),
    numericInput("n1", "Sample Size Group 1 (n1):", value = 50, min = 1, step = 1),
    numericInput("r2", "Responders Group 2 (r2):", value = 25, min = 0, step = 1),
    numericInput("n2", "Sample Size Group 2 (n2):", value = 50, min = 1, step = 1),
    numericInput("conf_level", "Confidence Level:", value = 0.95, min = 0.01, max = 0.99, step = 0.01)
  ),
  layout_columns(
    col_widths = c(6, 6),
    card(
      card_header("Chi-Square Statistic (with Continuity Correction)"),
      card_body(
        div(style = "font-size: 24px; font-weight: bold; text-align: center; padding: 20px;",
            textOutput("chisq", inline = TRUE))
      )
    ),
    card(
      card_header("Wilson Score CI Lower Limit (Group 1)"),
      card_body(
        div(style = "font-size: 24px; font-weight: bold; text-align: center; padding: 20px;",
            textOutput("ci_lower", inline = TRUE))
      )
    )
  ),
  card(
    card_header("Detailed Statistical Summary"),
    card_body(
      verbatimTextOutput("detailed_summary")
    )
  )
)

server <- function(input, output, session) {
  
  # Reactive validation and calculation using IntroStats::chisq.two.p
  analysis_result <- reactive({
    req(input$r1, input$n1, input$r2, input$n2, input$conf_level)
    
    validate(
      need(input$n1 > 0, "Sample size n1 must be greater than 0."),
      need(input$n2 > 0, "Sample size n2 must be greater than 0."),
      need(input$r1 >= 0 && input$r1 <= input$n1, "r1 must be between 0 and n1."),
      need(input$r2 >= 0 && input$r2 <= input$n2, "r2 must be between 0 and n2."),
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
  
  # Reactive calculation for Wilson score CI lower limit using IntroStats::ci.p
  wilson_lower <- reactive({
    req(input$r1, input$n1, input$conf_level)
    
    validate(
      need(input$n1 > 0, "Sample size n1 must be greater than 0."),
      need(input$r1 >= 0 && input$r1 <= input$n1, "r1 must be between 0 and n1.")
    )
    
    ci_res <- IntroStats::ci.p(
      r = input$r1,
      n = input$n1,
      conflev = input$conf_level,
      method = "Wilson Score"
    )
    ci_res[1]
  })
  
  # Output: chisq statistic (rounded to 4 decimal places, no extra text)
  output$chisq <- renderText({
    res <- analysis_result()
    format(round(as.numeric(res$chisq), 4), nsmall = 4)
  })
  
  # Output: ci_lower limit (rounded to 4 decimal places, no extra text)
  output$ci_lower <- renderText({
    lower_val <- wilson_lower()
    format(round(as.numeric(lower_val), 4), nsmall = 4)
  })
  
  # Output: Detailed text summary for complete context
  output$detailed_summary <- renderPrint({
    res <- analysis_result()
    cat("Method:\n", res$method, "\n\n")
    cat("Conclusion:\n", res$conclusion, " (p-value = ", format(res$p, scientific = TRUE), ")\n\n", sep = "")
    cat("Observed Table:\n")
    print(res$observed)
    cat("\nExpected Table:\n")
    print(res$expected)
    cat("\nEstimated Proportions (phat):\n")
    print(res$phat)
    cat("\nGroup 1 Exact CI:\n")
    print(res$p1.exact.ci)
    cat("Group 1 CI (Continuity Corrected Asymptotic):\n")
    print(res$p1.ci)
  })
}

shinyApp(ui = ui, server = server)