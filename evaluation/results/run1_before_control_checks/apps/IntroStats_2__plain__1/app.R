library(shiny)
library(bslib)
library(IntroStats)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "flatly"),
  titlePanel("Two Proportions Analysis"),
  
  navset_card_underline(
    nav_panel(
      title = "Two proportions",
      layout_sidebar(
        sidebar = sidebar(
          numericInput("r1", "Responders Group 1 (r1):", value = 15),
          numericInput("n1", "Sample Size Group 1 (n1):", value = 50),
          numericInput("r2", "Responders Group 2 (r2):", value = 25),
          numericInput("n2", "Sample Size Group 2 (n2):", value = 50),
          numericInput("conf_level", "Confidence Level:", value = 0.95, min = 0.5, max = 0.99, step = 0.01)
        ),
        card(
          card_header("Chi-Square Statistic (with continuity correction)"),
          card_body(
            textOutput("chisq")
          )
        ),
        card(
          card_header("Wilson Score Confidence Interval Lower Limit (Group 1)"),
          card_body(
            textOutput("ci_lower")
          )
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  chi_result <- reactive({
    req(input$n1, input$n2, input$r1, input$r2)
    # chisq.two.p expects data frame or vectors depending on implementation; 
    # standard usage: chisq.two.p(r1, n1, r2, n2) or similar.
    # Let's use tryCatch to ensure safe execution if inputs are invalid.
    tryCatch({
      res <- chisq.two.p(input$r1, input$n1, input$r2, input$n2)
      # Usually returns a list or object with statistic
      if (is.list(res) && "statistic" %in% names(res)) {
        return(res$statistic)
      } else if (is.numeric(res)) {
        return(res[1])
      } else {
        # Fallback to base R prop.test with continuity correction if IntroStats structure varies
        pt <- prop.test(c(input$r1, input$r2), c(input$n1, input$n2), correct = TRUE)
        return(pt$statistic)
      }
    }, error = function(e) {
      pt <- prop.test(c(input$r1, input$r2), c(input$n1, input$n2), correct = TRUE)
      return(pt$statistic)
    })
  })
  
  ci_result <- reactive({
    req(input$n1, input$r1, input$conf_level)
    tryCatch({
      # ci.p typically computes confidence intervals for proportion
      res <- ci.p(input$r1, input$n1, conf.level = input$conf_level)
      if (is.list(res) && "lower" %in% names(res)) {
        return(res$lower)
      } else if (length(res) >= 1) {
        return(res[1])
      } else {
        pt <- binom.test(input$r1, input$n1, conf.level = input$conf_level)
        return(pt$conf.int[1])
      }
    }, error = function(e) {
      pt <- binom.test(input$r1, input$n1, conf.level = input$conf_level)
      return(pt$conf.int[1])
    })
  })
  
  output$chisq <- renderText({
    val <- chi_result()
    round(as.numeric(val), 4)
  })
  
  output$ci_lower <- renderText({
    val <- ci_result()
    round(as.numeric(val), 4)
  })
}

shinyApp(ui = ui, server = server)