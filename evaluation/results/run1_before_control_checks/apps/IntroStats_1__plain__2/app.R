library(shiny)
library(bslib)
library(IntroStats)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "flatly"),
  titlePanel("Two-sample t test from summaries"),
  
  navset_tab(
    nav_panel(
      "Two-sample t test from summaries",
      sidebarLayout(
        sidebarPanel(
          h4("Group 1"),
          numericInput("mean1", "Mean 1", value = 10),
          numericInput("n1", "Sample Size 1", value = 20),
          numericInput("sd1", "Standard Deviation 1", value = 2),
          
          hr(),
          
          h4("Group 2"),
          numericInput("mean2", "Mean 2", value = 8.8),
          numericInput("n2", "Sample Size 2", value = 25),
          numericInput("sd2", "Standard Deviation 2", value = 3),
          
          hr(),
          selectInput("equal_var", "Equal Variances?", choices = c("yes", "no"), selected = "yes")
        ),
        
        mainPanel(
          card(
            card_header("Results"),
            layout_column_wrap(
              width = 1/2,
              value_box(
                title = "t statistic",
                value = textOutput("t_stat"),
                theme = "primary"
              ),
              value_box(
                title = "p-value",
                value = textOutput("p_value"),
                theme = "info"
              )
            )
          )
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  test_results <- reactive({
    eq <- if (input$equal_var == "yes") TRUE else FALSE
    two.mean.t(
      y1.bar = input$mean1,
      s1 = input$sd1,
      n1 = input$n1,
      y2.bar = input$mean2,
      s2 = input$sd2,
      n2 = input$n2,
      pooled = eq
    )
  })
  
  output$t_stat <- renderText({
    res <- test_results()
    round(res$t.obs, 4)
  })
  
  output$p_value <- renderText({
    res <- test_results()
    round(res$p.value, 4)
  })
}

shinyApp(ui = ui, server = server)