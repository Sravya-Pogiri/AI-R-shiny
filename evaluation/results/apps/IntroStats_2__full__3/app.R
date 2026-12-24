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
      card_header("Chi-Square Statistic (with Continuity Correction)"),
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
  ),
  card(
    card_header("Detailed Results & Diagnostics"),
    card_body(
      verbatimTextOutput("detailed_summary")
    )
  )
)

server <- function(input, output, session) {
  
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
  
  wilson_ci_group1 <- reactive({
    req(input$r1, input$n1, input$conf_level)
    validate(
      need(input$n1 > 0, "Sample size n1 must be greater than 0."),
      need(input$r1 >= 0 && input$r1 <= input$n1, "r1 must be between 0 and n1.")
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
    format(round(as.numeric(res$chisq), 4), nsmall = 4)
  })
  
  output$ci_lower <- renderText({
    ci_vals <- wilson_ci_group1()
    req(ci_vals)
    format(round(as.numeric(ci_vals[1]), 4), nsmall = 4)
  })
  
  output$detailed_summary <- renderPrint({
    res <- analysis_result()
    req(res)
    cat("--- Chi-Square Test Results ---\n")
    cat("Chi-square Statistic:", res$chisq, "\n")
    cat("P-value:", res$p, "\n")
    cat("Conclusion:", res$conclusion, "\n\n")
    
    cat("--- Observed Table ---\n")
    print(res$observed)
    cat("\n--- Expected Table ---\n")
    print(res$expected)
    
    cat("\n--- Proportion Estimates ---\n")
    print(res$phat)
    
    cat("\n--- Group 1 Confidence Intervals ---\n")
    cat("Exact CI:", res$p1.exact.ci, "\n")
    cat("Asymptotic Normal with Continuity:", res$p1.ci, "\n")
    
    cat("\n--- Group 2 Confidence Intervals ---\n")
    cat("Exact CI:", res$p2.exact.ci, "\n")
    cat("Asymptotic Normal with Continuity:", res$p2.ci, "\n")
  })
}

shinyApp(ui = ui, server = server)