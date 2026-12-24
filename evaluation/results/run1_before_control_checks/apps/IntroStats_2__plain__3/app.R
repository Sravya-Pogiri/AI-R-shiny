library(shiny)
library(bslib)
library(IntroStats)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "minty"),
  titlePanel("Two Proportions Analysis"),
  
  navset_card_tab(
    nav_panel(
      title = "Two proportions",
      layout_sidebar(
        sidebar = sidebar(
          numericInput("r1", "Group 1 Responders (r1):", value = 15),
          numericInput("n1", "Group 1 Sample Size (n1):", value = 50),
          numericInput("r2", "Group 2 Responders (r2):", value = 25),
          numericInput("n2", "Group 2 Sample Size (n2):", value = 50),
          numericInput("conf_level", "Confidence Level:", value = 0.95, min = 0.5, max = 0.999, step = 0.01)
        ),
        
        layout_columns(
          card(
            card_header("Chi-Square Statistic (with Continuity Correction)"),
            card_body(
              textOutput("chisq")
            )
          ),
          card(
            card_header("Group 1 Wilson Score CI (Lower Limit)"),
            card_body(
              textOutput("ci_lower")
            )
          )
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  calc_chisq <- reactive({
    req(input$n1, input$n2, input$r1, input$r2)
    tryCatch({
      res <- chisq.two.p(input$r1, input$n1, input$r2, input$n2)
      # Extract chi-square statistic with continuity correction
      if (!is.null(res$statistic)) {
        return(as.numeric(res$statistic))
      } else {
        # Fallback manual calculation if function structure differs slightly
        tbl <- matrix(c(input$r1, input$n1 - input$r1, 
                        input$r2, input$n2 - input$r2), nrow = 2)
        chisq_res <- chisq.test(tbl, correct = TRUE)
        return(as.numeric(chisq_res$statistic))
      }
    }, error = function(e) {
      NA
    })
  })
  
  calc_ci <- reactive({
    req(input$n1, input$r1, input$conf_level)
    tryCatch({
      ci_res <- ci.p(input$r1, input$n1, conf.level = input$conf_level, method = "wilson")
      if (!is.null(ci_res$lower)) {
        return(as.numeric(ci_res$lower))
      } else if (length(ci_res) >= 1) {
        return(as.numeric(ci_res[1]))
      } else {
        NA
      }
    }, error = function(e) {
      # Manual Wilson score interval fallback if ci.p argument/output varies
      p <- input$r1 / input$n1
      n <- input$n1
      z <- qnorm(1 - (1 - input$conf_level) / 2)
      denominator <- 1 + (z^2) / n
      center <- (p + (z^2) / (2 * n)) / denominator
      spread <- (z * sqrt((p * (1 - p) / n) + (z^2 / (4 * n^2)))) / denominator
      return(center - spread)
    })
  })
  
  output$chisq <- renderText({
    val <- calc_chisq()
    round(val, 4)
  })
  
  output$ci_lower <- renderText({
    val <- calc_ci()
    round(val, 4)
  })
}

shinyApp(ui, server)