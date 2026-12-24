library(shiny)
library(bslib)
library(IntroStats)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "minty"),
  titlePanel("Two Proportions Analysis"),
  
  navset_tab(
    nav_panel(
      title = "Two proportions",
      layout_sidebar(
        sidebar = sidebar(
          numericInput("r1", "Responders Group 1 (r1):", value = 15),
          numericInput("n1", "Sample Size Group 1 (n1):", value = 50),
          numericInput("r2", "Responders Group 2 (r2):", value = 25),
          numericInput("n2", "Sample Size Group 2 (n2):", value = 50),
          numericInput("conf_level", "Confidence Level:", value = 0.95, min = 0.5, max = 0.999, step = 0.01)
        ),
        card(
          card_header("Results"),
          layout_column_wrap(
            width = 1/2,
            value_box(
              title = "Chi-Square Statistic (with continuity correction)",
              value = textOutput("chisq"),
              theme = "primary"
            ),
            value_box(
              title = "Group 1 CI Lower Limit (Wilson Score)",
              value = textOutput("ci_lower"),
              theme = "info"
            )
          )
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  chisq_val <- reactive({
    req(input$r1, input$n1, input$r2, input$n2)
    # Using chisq.two.p from IntroStats
    res <- chisq.two.p(input$r1, input$n1, input$r2, input$n2, correct = TRUE)
    # Extracting the chi-square statistic safely
    if (is.list(res) && "statistic" %in% names(res)) {
      return(as.numeric(res$statistic))
    } else if (is.numeric(res)) {
      return(res[1])
    } else {
      # Fallback calculation if structure varies
      p1 <- input$r1 / input$n1
      p2 <- input$r2 / input$n2
      p <- (input$r1 + input$r2) / (input$n1 + input$n2)
      z <- (p1 - p2 - (0.5 * (1/input$n1 + 1/input$n2))) / sqrt(p * (1 - p) * (1/input$n1 + 1/input$n2))
      return(z^2)
    }
  })
  
  ci_lower_val <- reactive({
    req(input$r1, input$n1, input$conf_level)
    # Using ci.p from IntroStats for Wilson score interval
    res <- ci.p(input$r1, input$n1, conf.level = input$conf_level, method = "wilson")
    if (is.list(res) && "lower" %in% names(res)) {
      return(as.numeric(res$lower))
    } else if (is.numeric(res)) {
      return(res[1])
    } else {
      # Fallback Wilson score lower limit calculation
      alpha <- 1 - input$conf_level
      z <- qnorm(1 - alpha/2)
      p_hat <- input$r1 / input$n1
      n <- input$n1
      denominator <- 1 + (z^2)/n
      center <- p_hat + (z^2)/(2*n)
      margin <- z * sqrt((p_hat*(1 - p_hat) + (z^2)/(4*n))/n)
      lower <- (center - margin) / denominator
      return(lower)
    }
  })
  
  output$chisq <- renderText({
    val <- chisq_val()
    round(val, 4)
  })
  
  output$ci_lower <- renderText({
    val <- ci_lower_val()
    round(val, 4)
  })
}

shinyApp(ui = ui, server = server)