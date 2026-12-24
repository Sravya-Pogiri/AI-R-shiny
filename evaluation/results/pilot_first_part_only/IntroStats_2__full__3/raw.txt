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
    numericInput("conf_level", "Confidence Level:", value = 0.95, min = 0.5, max = 0.99, step = 0.01)
  ),
  navset_card_tab(
    nav_panel(
      "Two proportions",
      layout_columns(
        col_widths = c(6, 6),
        value_box(
          title = "Chi-Square Statistic (Corrected)",
          value = textOutput("chisq"),
          showcase = bsicons::bs_icon("calculator"),
          theme = "primary"
        ),
        value_box(
          title = "Wilson Score CI Lower Limit (Group 1)",
          value = textOutput("ci_lower"),
          showcase = bsicons::bs_icon("shield-check"),
          theme = "info"
        )
      ),
      card(
        card_header("Detailed Analysis Results"),
        verbatimTextOutput("detailed_summary")
      )
    )
  )
)

server <- function(input, output, session) {
  
  # Reactive validation and execution of IntroStats::chisq.two.p
  analysis_result <- reactive({
    req(input$r1, input$n1, input$r2, input$n2, input$conf_level)
    
    validate(
      need(input$n1 > 0, "Sample size n1 must be greater than 0."),
      need(input$n2 > 0, "Sample size n2 must be greater than 0."),
      need(input$r1 >= 0 && input$r1 <= input$n1, "r1 must be between 0 and n1."),
      need(input$r2 >= 0 && input$r2 <= input$n2, "r2 must be between 0 and n2."),
      need(input$conf_level > 0 && input$conf_level < 1, "Confidence level must be between 0 and 1.")
    )
    
    # Call chisq.two.p with user inputs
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
  
  # Reactive calculation for Wilson Score CI lower limit of group 1 using ci.p
  wilson_lower_g1 <- reactive({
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
  
  # Output: chisq statistic (rounded to 4 decimal places, no label)
  output$chisq <- renderText({
    res <- analysis_result()
    sprintf("%.4f", as.numeric(res$chisq))
  })
  
  # Output: ci_lower (Wilson score CI lower limit for group 1, rounded to 4 decimal places, no label)
  output$ci_lower <- renderText({
    lower_val <- wilson_lower_g1()
    sprintf("%.4f", as.numeric(lower_val))
  })
  
  # Detailed summary for context
  output$detailed_summary <- renderPrint({
    res <- analysis_result()
    cat("Method:\n", res$method, "\n\n")
    cat("P-value:\n", res$p, "\n\n")
    cat("Conclusion:\n", res$conclusion, "\n\n")
    cat("Observed Table:\n")
    print(res$observed)
    cat("\nGroup 1 Proportions Estimates & CI:\n")
    cat("phat 1:", res$phat[1], "\n")
    cat("Exact CI:", res$p1.exact.ci, "\n")
    cat("Asymptotic CI (with continuity):", res$p1.ci, "\n")
  })
  
}

shinyApp(ui = ui, server = server)