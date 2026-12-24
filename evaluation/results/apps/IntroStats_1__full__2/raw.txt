library(shiny)
library(bslib)
library(IntroStats)

ui <- page_sidebar(
  title = "Two-Sample t Test from Summaries",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Summary Statistics",
    numericInput("mean1", "Sample 1 Mean (mean1):", value = 10),
    numericInput("n1", "Sample 1 Size (n1):", value = 20, min = 1, step = 1),
    numericInput("sd1", "Sample 1 SD (sd1):", value = 2, min = 0.0001, step = 0.1),
    hr(),
    numericInput("mean2", "Sample 2 Mean (mean2):", value = 8.8),
    numericInput("n2", "Sample 2 Size (n2):", value = 25, min = 1, step = 1),
    numericInput("sd2", "Sample 2 SD (sd2):", value = 3, min = 0.0001, step = 0.1),
    hr(),
    selectInput("equal_var", "Equal Variances Assumed?", choices = c("yes", "no"), selected = "yes")
  ),
  layout_columns(
    col_widths = c(6, 6),
    card(
      card_header("t Statistic (t0)"),
      card_body(
        div(style = "font-size: 28px; font-weight: bold; text-align: center; color: #0054AD;",
            textOutput("t_stat"))
      )
    ),
    card(
      card_header("p-value"),
      card_body(
        div(style = "font-size: 28px; font-weight: bold; text-align: center; color: #28a745;",
            textOutput("p_value"))
      )
    )
  ),
  card(
    card_header("Detailed Test Results"),
    card_body(
      verbatimTextOutput("full_summary")
    )
  )
)

server <- function(input, output, session) {
  
  test_result <- reactive({
    req(input$mean1, input$n1, input$sd1, input$mean2, input$n2, input$sd2)
    validate(
      need(input$n1 > 1, "Sample 1 size must be greater than 1"),
      need(input$n2 > 1, "Sample 2 size must be greater than 1"),
      need(input$sd1 > 0, "Sample 1 SD must be positive"),
      need(input$sd2 > 0, "Sample 2 SD must be positive")
    )
    
    eq_var <- ifelse(input$equal_var == "yes", TRUE, FALSE)
    
    # Call IntroStats::two.mean.t using summary statistics parameters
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
    sprintf("%.4f", res$t0)
  })
  
  output$p_value <- renderText({
    res <- test_result()
    req(res$p)
    sprintf("%.4f", res$p)
  })
  
  output$full_summary <- renderPrint({
    res <- test_result()
    print(res)
  })
}

shinyApp(ui = ui, server = server)