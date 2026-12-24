library(shiny)
library(bslib)
library(IntroStats)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "flatly"),
  titlePanel("Two Proportions Analysis"),
  
  sidebarLayout(
    sidebarPanel(
      numericInput("r1", "Responders Group 1 (r1):", value = 15),
      numericInput("n1", "Sample Size Group 1 (n1):", value = 50),
      numericInput("r2", "Responders Group 2 (r2):", value = 25),
      numericInput("n2", "Sample Size Group 2 (n2):", value = 50),
      numericInput("conf_level", "Confidence Level:", value = 0.95, min = 0.5, max = 0.999, step = 0.01)
    ),
    
    mainPanel(
      navset_card_tab(
        nav_panel(
          title = "Two proportions",
          layout_columns(
            card(
              card_header("Chi-square Statistic (with Continuity Correction)"),
              textOutput("chisq")
            ),
            card(
              card_header("Wilson Score CI Lower Limit (Group 1)"),
              textOutput("ci_lower")
            )
          )
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  output$chisq <- renderText({
    req(input$n1, input$n2, input$r1, input$r2)
    tryCatch({
      res <- chisq.two.p(input$r1, input$n1, input$r2, input$n2)
      # Extract chi-square statistic with continuity correction
      stat <- res$statistic
      round(as.numeric(stat), 4)
    }, error = function(e) {
      NA
    })
  })
  
  output$ci_lower <- renderText({
    req(input$n1, input$r1, input$conf_level)
    tryCatch({
      res <- ci.p(input$r1, input$n1, conf.level = input$conf_level, method = "wilson")
      # Extract lower limit
      lower <- res[1]
      round(as.numeric(lower), 4)
    }, error = function(e) {
      NA
    })
  })
  
}

shinyApp(ui = ui, server = server)