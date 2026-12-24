library(shiny)
library(bslib)
library(IntroStats)

ui <- page_sidebar(
  title = "Two-Sample t Test from Summaries",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Summary Statistics",
    numericInput("mean1", "Sample 1 Mean (x1bar)", value = 10),
    numericInput("n1", "Sample 1 Size (n1)", value = 20, min = 1, step = 1),
    numericInput("sd1", "Sample 1 SD (s1)", value = 2, min = 0.0001, step = 0.1),
    
    hr(),
    
    numericInput("mean2", "Sample 2 Mean (x2bar)", value = 8.8),
    numericInput("n2", "Sample 2 Size (n2)", value = 25, min = 1, step = 1),
    numericInput("sd2", "Sample 2 SD (s2)", value = 3, min = 0.0001, step = 0.1),
    
    hr(),
    
    selectInput("equal_var", "Equal Variances Assumed?", choices = c("yes", "no"), selected = "yes")
  ),
  
  navset_card_tab(
    nav_panel(
      "Two-sample t test from summaries",
      layout_columns(
        col_widths = c(6, 6),
        card(
          card_header("t Test Statistic"),
          card_body(
            class = "text-center",
            h2(textOutput("t_stat", inline = TRUE))
          )
        ),
        card(
          card_header("p-Value"),
          card_body(
            class = "text-center",
            h2(textOutput("p_value", inline = TRUE))
          )
        )
      ),
      card(
        card_header("Detailed Results Summary"),
        card_body(
          verbatimTextOutput("full_summary")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  test_result <- reactive({
    req(input$mean1, input$n1, input$sd1, input$mean2, input$n2, input$sd2, input$equal_var)
    
    eq_var <- (input$equal_var == "yes")
    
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
    round(res$t0, 4)
  })
  
  output$p_value <- renderText({
    res <- test_result()
    req(res$p)
    round(res$p, 4)
  })
  
  output$full_summary <- renderPrint({
    res <- test_result()
    print(res)
  })
}

shinyApp(ui = ui, server = server)