library(shiny)
library(bslib)
library(IntroStats)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "bootstrap"),
  titlePanel("Two-sample t test from summaries"),
  
  navset_pill(
    nav_panel(
      "Two-sample t test from summaries",
      sidebarLayout(
        sidebarPanel(
          h4("Group 1"),
          numericInput("mean1", "mean1", value = 10),
          numericInput("n1", "n1", value = 20),
          numericInput("sd1", "sd1", value = 2),
          
          hr(),
          
          h4("Group 2"),
          numericInput("mean2", "mean2", value = 8.8),
          numericInput("n2", "n2", value = 25),
          numericInput("sd2", "sd2", value = 3),
          
          hr(),
          selectInput("equal_var", "equal_var", choices = c("yes", "no"), selected = "yes")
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
      m1 = input$mean1, 
      s1 = input$sd1, 
      n1 = input$n1,
      m2 = input$mean2, 
      s2 = input$sd2, 
      n2 = input$n2,
      var.equal = eq
    )
  })
  
  output$t_stat <- renderText({
    res <- test_results()
    round(res$statistic, 4)
  })
  
  output$p_value <- renderText({
    res <- test_results()
    round(res$p.value, 4)
  })
}

shinyApp(ui = ui, server = server)