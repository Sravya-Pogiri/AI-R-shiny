library(shiny)
library(bslib)
library(IntroStats)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "flatly"),
  titlePanel("Two Proportions Analysis"),
  sidebarLayout(
    sidebarPanel(
      numericInput("r1", "Group 1 Responders (r1):", value = 15),
      numericInput("n1", "Group 1 Sample Size (n1):", value = 50),
      numericInput("r2", "Group 2 Responders (r2):", value = 25),
      numericInput("n2", "Group 2 Sample Size (n2):", value = 50),
      numericInput("conf_level", "Confidence Level:", value = 0.95, min = 0.5, max = 0.999, step = 0.01)
    ),
    mainPanel(
      navset_card_tab(
        nav_panel(
          title = "Two proportions",
          card(
            card_header("Chi-Square Statistic (with continuity correction)"),
            textOutput("chisq")
          ),
          card(
            card_header("Group 1 Wilson Score CI (Lower Limit)"),
            textOutput("ci_lower")
          )
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  output$chisq <- renderText({
    req(input$r1, input$n1, input$r2, input$n2)
    tryCatch({
      res <- chisq.two.p(input$r1, input$n1, input$r2, input$n2)
      val <- res$statistic
      round(val, 4)
    }, error = function(e) {
      NA
    })
  })
  
  output$ci_lower <- renderText({
    req(input$r1, input$n1, input$conf_level)
    tryCatch({
      res <- ci.p(input$r1, input$n1, conf.level = input$conf_level, method = "wilson")
      val <- res$lower
      round(val, 4)
    }, error = function(e) {
      NA
    })
  })
  
}

shinyApp(ui = ui, server = server)