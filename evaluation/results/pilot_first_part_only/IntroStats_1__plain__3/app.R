library(shiny)
library(bslib)
library(IntroStats)

ui <- page_fluid(
  theme = bs_theme(version = 5),
  title = "Two-sample t test from summaries",
  
  navset_tab(
    nav_panel(
      "Two-sample t test from summaries",
      layout_sidebar(
        sidebar = sidebar(
          h4("Group 1"),
          numericInput("mean1", "Mean 1", value = 10),
          numericInput("n1", "Sample size 1", value = 20),
          numericInput("sd1", "SD 1", value = 2),
          
          hr(),
          
          h4("Group 2"),
          numericInput("mean2", "Mean 2", value = 8.8),
          numericInput("n2", "Sample size 2", value = 25),
          numericInput("sd2", "SD 2", value = 3),
          
          hr(),
          
          selectInput("equal_var", "Equal variances assumed?", choices = c("yes", "no"), selected = "yes")
        ),
        
        card(
          card_header("Test Results"),
          card_body(
            p(strong("t statistic:")),
            verbatimTextOutput("t_stat", placeholder = FALSE),
            
            p(strong("p-value:")),
            verbatimTextOutput("p_value", placeholder = FALSE)
          )
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  test_results <- reactive({
    eq <- if (input$equal_var == "yes") TRUE else FALSE
    
    res <- two.mean.t(
      y1.bar = input$mean1,
      s1 = input$sd1,
      n1 = input$n1,
      y2.bar = input$mean2,
      s2 = input$sd2,
      n2 = input$n2,
      alternative = "two.sided",
      mu = 0,
      var.equal = eq
    )
    
    list(
      t = res$statistic,
      p = res$p.value
    )
  })
  
  output$t_stat <- renderText({
    round(test_results()$t, 4)
  })
  
  output$p_value <- renderText({
    round(test_results()$p, 4)
  })
}

shinyApp(ui = ui, server = server)