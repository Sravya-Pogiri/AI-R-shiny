library(shiny)
library(bslib)
library(IntroStats)

ui <- page_sidebar(
  title = "Two-Sample t Test from Summaries",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Group 1 Statistics",
    numericInput("mean1", "Sample 1 Mean (x1bar)", value = 10),
    numericInput("n1", "Sample 1 Size (n1)", value = 20, min = 1, step = 1),
    numericInput("sd1", "Sample 1 SD (s1)", value = 2, min = 0, step = 0.01),
    hr(),
    h5("Group 2 Statistics"),
    numericInput("mean2", "Sample 2 Mean (x2bar)", value = 8.8),
    numericInput("n2", "Sample 2 Size (n2)", value = 25, min = 1, step = 1),
    numericInput("sd2", "Sample 2 SD (s2)", value = 3, min = 0, step = 0.01),
    hr(),
    selectInput("equal_var", "Equal Variances Assumed?", choices = c("yes", "no"), selected = "yes")
  ),
  navset_card_tab(
    nav_panel(
      "Two-sample t test from summaries",
      layout_columns(
        col_widths = c(6, 6),
        value_box(
          title = "t Statistic",
          value = textOutput("t_stat"),
          showcase = bsicons::bs_icon("graph-up"),
          theme = "primary"
        ),
        value_box(
          title = "p-Value",
          value = textOutput("p_value"),
          showcase = bsicons::bs_icon("percent"),
          theme = "info"
        )
      ),
      card(
        card_header("Detailed Results Summary"),
        verbatimTextOutput("full_summary")
      )
    )
  )
)

server <- function(input, output, session) {
  
  # Reactive execution of two.mean.t using summary statistics inputs
  test_result <- reactive({
    req(input$mean1, input$n1, input$sd1, input$mean2, input$n2, input$sd2, input$equal_var)
    
    eq_var <- (input$equal_var == "yes")
    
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
  
  # Output t_stat: exactly the number rounded to 4 decimal places with no extra text
  output$t_stat <- renderText({
    res <- test_result()
    req(res$t0)
    round(res$t0, 4)
  })
  
  # Output p_value: exactly the number rounded to 4 decimal places with no extra text
  output$p_value <- renderText({
    res <- test_result()
    req(res$p)
    round(res$p, 4)
  })
  
  # Full summary output for complete visibility
  output$full_summary <- renderPrint({
    res <- test_result()
    print(res)
  })
}

shinyApp(ui = ui, server = server)