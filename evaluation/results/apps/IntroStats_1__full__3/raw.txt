library(shiny)
library(bslib)
library(IntroStats)

ui <- page_sidebar(
  title = "Two-Sample t Test from Summaries",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Group 1 Statistics",
    numericInput("mean1", "Mean 1", value = 10),
    numericInput("n1", "Sample Size 1", value = 20, min = 2, step = 1),
    numericInput("sd1", "SD 1", value = 2, min = 0.0001, step = 0.1),
    hr(),
    h4("Group 2 Statistics"),
    numericInput("mean2", "Mean 2", value = 8.8),
    numericInput("n2", "Sample Size 2", value = 25, min = 2, step = 1),
    numericInput("sd2", "SD 2", value = 3, min = 0.0001, step = 0.1),
    hr(),
    h4("Test Options"),
    selectInput("equal_var", "Equal Variances Assumed?", choices = c("yes" = "yes", "no" = "no"), selected = "yes")
  ),
  navset_card_tab(
    nav_panel(
      "Two-sample t test from summaries",
      layout_columns(
        col_widths = c(6, 6),
        card(
          card_header("t Test Statistic"),
          card_body(
            h3(textOutput("t_stat"), class = "text-center text-primary")
          )
        ),
        card(
          card_header("p-Value"),
          card_body(
            h3(textOutput("p_value"), class = "text-center text-success")
          )
        )
      ),
      card(
        card_header("Detailed Results Summary"),
        card_body(
          verbatimTextOutput("detailed_summary")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  test_result <- reactive({
    req(input$mean1, input$n1, input$sd1, input$mean2, input$n2, input$sd2, input$equal_var)
    
    validate(
      need(input$n1 > 1, "Sample size 1 must be greater than 1."),
      need(input$n2 > 1, "Sample size 2 must be greater than 1."),
      need(input$sd1 > 0, "Standard deviation 1 must be positive."),
      need(input$sd2 > 0, "Standard deviation 2 must be positive.")
    )
    
    eq_var <- (input$equal_var == "yes")
    
    # Call IntroStats::two.mean.t using summary statistics inputs
    IntroStats::two.mean.t(
      x1bar = input$mean1,
      n1 = input$n1,
      s1 = input$sd1,
      x2bar = input$mean2,
      n2 = input$n2,
      s2 = input$sd2,
      equal.variance = eq_var,
      uneqvar.method = "Welch",
      tail = "two",
      delta0 = 0,
      alpha = 0.05
    )
  })
  
  output$t_stat <- renderText({
    res <- test_result()
    req(res$t0)
    round(res$t0, 4)
  })
  
  output$p_value <- renderText({
    res <- test_result()
    req(res$p)
    round(res$p, 4)
  })
  
  output$detailed_summary <- renderPrint({
    res <- test_result()
    req(res)
    cat("--- Two-Sample t Test Results ---\n")
    cat("Mean Difference (mu1 - mu2):", round(res$mu_diff, 4), "\n")
    cat("t Statistic:", round(res$t0, 4), "\n")
    cat("p-Value:", format.pval(res$p, digits = 4, eps = 0.0001), "\n")
    cat("Degrees of Freedom:", if(length(res$df) == 1) round(res$df, 2) else paste(round(res$df, 2), collapse = ", "), "\n")
    cat("Confidence Interval (95%): [", round(res$CI[1], 4), ",", round(res$CI[2], 4), "]\n")
    cat("Conclusion:", res$conclusion, "\n")
  })
}

shinyApp(ui, server)