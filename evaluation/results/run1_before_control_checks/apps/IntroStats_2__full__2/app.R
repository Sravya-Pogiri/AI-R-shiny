library(shiny)
library(bslib)
library(IntroStats)

ui <- page_sidebar(
  title = "Two Proportions Comparison",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Input Parameters",
    numericInput("r1", "Responders Group 1 (r1)", value = 15, min = 0, step = 1),
    numericInput("n1", "Sample Size Group 1 (n1)", value = 50, min = 1, step = 1),
    numericInput("r2", "Responders Group 2 (r2)", value = 25, min = 0, step = 1),
    numericInput("n2", "Sample Size Group 2 (n2)", value = 50, min = 1, step = 1),
    numericInput("conf_level", "Confidence Level (conflev)", value = 0.95, min = 0.5, max = 0.999, step = 0.01),
    helpText("Results update automatically upon input change.")
  ),
  navset_card_tab(
    nav_panel(
      "Two proportions",
      layout_columns(
        col_widths = c(6, 6),
        card(
          card_header("Chi-Square Statistic"),
          card_body(
            p("Chi-square statistic with continuity correction comparing the two proportions:"),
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
      ),
      card(
        card_header("Detailed Analysis Summary"),
        card_body(
          verbatimTextOutput("detailed_summary")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  # Validate inputs to ensure sensible values before calculation
  validated_inputs <- reactive({
    req(input$r1, input$n1, input$r2, input$n2, input$conf_level)
    
    validate(
      need(input$n1 > 0, "Sample size n1 must be greater than 0."),
      need(input$n2 > 0, "Sample size n2 must be greater than 0."),
      need(input$r1 >= 0 && input$r1 <= input$n1, "r1 must be between 0 and n1."),
      need(input$r2 >= 0 && input$r2 <= input$n2, "r2 must be between 0 and n2."),
      need(input$conf_level > 0 && input$conf_level < 1, "Confidence level must be between 0 and 1.")
    )
    
    list(
      r1 = input$r1,
      n1 = input$n1,
      r2 = input$r2,
      n2 = input$n2,
      conflev = input$conf_level
    )
  })
  
  # Call chisq.two.p from IntroStats package
  chisq_result <- reactive({
    params <- validated_inputs()
    IntroStats::chisq.two.p(
      r1 = params$r1,
      n1 = params$n1,
      r2 = params$r2,
      n2 = params$n2,
      correct = TRUE,
      alpha = 1 - params$conflev,
      conflev = params$conflev
    )
  })
  
  # Call ci.p directly for Wilson Score lower limit on group 1
  wilson_ci_group1 <- reactive({
    params <- validated_inputs()
    IntroStats::ci.p(
      r = params$r1,
      n = params$n1,
      conflev = params$conflev,
      method = "Wilson Score"
    )
  })
  
  # Output 1: chisq statistic (rounded to 4 decimal places, no label)
  output$chisq <- renderText({
    res <- chisq_result()
    val <- as.numeric(res$chisq)
    sprintf("%.4f", val)
  })
  
  # Output 2: ci_lower (Wilson score lower limit for group 1, rounded to 4 decimal places, no label)
  output$ci_lower <- renderText({
    ci_vals <- wilson_ci_group1()
    sprintf("%.4f", ci_vals[1])
  })
  
  # Detailed summary for review
  output$detailed_summary <- renderPrint({
    res <- chisq_result()
    params <- validated_inputs()
    
    cat("=== Two Proportions Test Summary ===\n")
    cat(sprintf("Group 1: r1 = %d, n1 = %d (p̂1 = %.4f)\n", params$r1, params$n1, res$phat[1]))
    cat(sprintf("Group 2: r2 = %d, n2 = %d (p̂2 = %.4f)\n", params$r2, params$n2, res$phat[2]))
    cat(sprintf("Chi-Square Statistic (corrected): %.4f\n", res$chisq))
    cat(sprintf("p-value: %g\n", res$p))
    cat(sprintf("Conclusion (alpha = %.3f): %s\n\n", 1 - params$conflev, res$conclusion))
    
    cat(sprintf("Wilson Score CI for Group 1 (conflev = %.2f):\n", params$conflev))
    wilson_full <- IntroStats::ci.p(params$r1, params$n1, params$conflev, "Wilson Score")
    cat(sprintf("  Lower: %.4f\n  Upper: %.4f\n", wilson_full[1], wilson_full[2]))
  })
}

shinyApp(ui = ui, server = server)