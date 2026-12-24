library(shiny)
library(bslib)
library(IntroStats)

ui <- page_sidebar(
  title = "Two Proportions Comparison",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Input Parameters",
    numericInput("r1", "Responders (Group 1 - r1):", value = 15, min = 0, step = 1),
    numericInput("n1", "Sample Size (Group 1 - n1):", value = 50, min = 1, step = 1),
    numericInput("r2", "Responders (Group 2 - r2):", value = 25, min = 0, step = 1),
    numericInput("n2", "Sample Size (Group 2 - n2):", value = 50, min = 1, step = 1),
    numericInput("conf_level", "Confidence Level (conflev):", value = 0.95, min = 0.01, max = 0.99, step = 0.01),
    helpText("Results update automatically.")
  ),
  layout_columns(
    col_widths = c(6, 6),
    card(
      card_header("Chi-Square Statistic"),
      card_body(
        p("Chi-square test statistic with continuity correction:"),
        tags$h3(textOutput("chisq"))
      )
    ),
    card(
      card_header("Wilson Score CI Lower Limit"),
      card_body(
        p("Lower limit of the Wilson Score confidence interval for Group 1:"),
        tags$h3(textOutput("ci_lower"))
      )
    )
  ),
  card(
    card_header("Detailed Analysis Summary"),
    card_body(
      verbatimTextOutput("summary_text")
    )
  )
)

server <- function(input, output, session) {
  
  # Reactive validation and calculation for chisq.two.p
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
  
  # Reactive calculation for Wilson Score CI lower limit for Group 1
  wilson_ci_g1 <- reactive({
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
  
  output$chisq <- renderText({
    res <- analysis_result()
    formatC(res$chisq, format = "f", digits = 4)
  })
  
  output$ci_lower <- renderText({
    lower_val <- wilson_ci_g1()
    formatC(lower_val, format = "f", digits = 4)
  })
  
  output$summary_text <- renderPrint({
    res <- analysis_result()
    cat("Method:", res$method, "\n")
    cat("P-value:", res$p, "\n")
    cat("Conclusion:", res$conclusion, "\n\n")
    cat("Observed Table:\n")
    print(res$observed)
    cat("\nExpected Table:\n")
    print(res$expected)
    cat("\nGroup 1 Proportions Estimates & CIs:\n")
    cat("  p1.hat:", res$phat[1], "\n")
    cat("  Exact CI:", res$p1.exact.ci, "\n")
    cat("  Asymptotic CI (correct=TRUE):", res$p1.ci, "\n")
    cat("\nGroup 2 Proportions Estimates & CIs:\n")
    cat("  p2.hat:", res$phat[2], "\n")
    cat("  Exact CI:", res$p2.exact.ci, "\n")
    cat("  Asymptotic CI (correct=TRUE):", res$p2.ci, "\n")
  })
}

shinyApp(ui, server)