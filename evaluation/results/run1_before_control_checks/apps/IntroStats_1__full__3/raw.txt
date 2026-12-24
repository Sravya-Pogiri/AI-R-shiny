library(shiny)
library(bslib)
library(IntroStats)

ui <- page_sidebar(
  title = "Two-Sample t Test from Summaries",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Group 1 Statistics",
    numericInput("mean1", "Group 1 Mean (x1bar)", value = 10),
    numericInput("n1", "Group 1 Size (n1)", value = 20, min = 2, step = 1),
    numericInput("sd1", "Group 1 SD (s1)", value = 2, min = 0.0001, step = 0.1),
    
    hr(),
    h4("Group 2 Statistics"),
    numericInput("mean2", "Group 2 Mean (x2bar)", value = 8.8),
    numericInput("n2", "Group 2 Size (n2)", value = 25, min = 2, step = 1),
    numericInput("sd2", "Group 2 SD (s2)", value = 3, min = 0.0001, step = 0.1),
    
    hr(),
    selectInput("equal_var", "Equal Variances Assumed?", choices = c("yes" = "yes", "no" = "no"), selected = "yes")
  ),
  
  navset_card_tab(
    nav_panel(
      "Two-sample t test from summaries",
      card(
        card_header("Test Results"),
        card_body(
          layout_column_wrap(
            width = 1/2,
            value_box(
              title = "t Statistic (t0)",
              value = textOutput("t_stat"),
              showcase = bsicons::bs_icon("graph-up"),
              theme = "primary"
            ),
            value_box(
              title = "p-value",
              value = textOutput("p_value"),
              showcase = bsicons::bs_icon("calculator"),
              theme = "info"
            )
          ),
          hr(),
          h4("Detailed Test Output"),
          verbatimTextOutput("full_summary")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  # Reactive validation and calculation using IntroStats::two.mean.t
  t_result <- reactive({
    req(input$mean1, input$n1, input$sd1, input$mean2, input$n2, input$sd2, input$equal_var)
    
    validate(
      need(input$n1 > 1, "Sample 1 size must be greater than 1."),
      need(input$n2 > 1, "Sample 2 size must be greater than 1."),
      need(input$sd1 > 0, "Sample 1 SD must be greater than 0."),
      need(input$sd2 > 0, "Sample 2 SD must be greater than 0.")
    )
    
    eq_var <- (input$equal_var == "yes")
    
    # Calling the custom function from IntroStats as specified
    if (eq_var) {
      IntroStats::two.mean.t(
        x1bar = input$mean1,
        n1 = input$n1,
        s1 = input$sd1,
        x2bar = input$mean2,
        n2 = input$n2,
        s2 = input$sd2,
        equal.variance = TRUE,
        tail = "two",
        delta0 = 0,
        alpha = 0.05
      )
    } else {
      IntroStats::two.mean.t(
        x1bar = input$mean1,
        n1 = input$n1,
        s1 = input$sd1,
        x2bar = input$mean2,
        n2 = input$n2,
        s2 = input$sd2,
        equal.variance = FALSE,
        uneqvar.method = "Welch",
        tail = "two",
        delta0 = 0,
        alpha = 0.05
      )
    }
  })
  
  # Required output: t_stat showing only the number rounded to 4 decimal places
  output$t_stat <- renderText({
    res <- t_result()
    req(res$t0)
    round(res$t0, 4)
  })
  
  # Required output: p_value showing only the number rounded to 4 decimal places
  output$p_value <- renderText({
    res <- t_result()
    req(res$p)
    round(res$p, 4)
  })
  
  # Detailed summary text output for completeness
  output$full_summary <- renderPrint({
    res <- t_result()
    print(res)
  })
}

shinyApp(ui = ui, server = server)