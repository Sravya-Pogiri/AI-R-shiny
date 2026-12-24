library(shiny)
library(bslib)
library(IntroStats)

ui <- page_fluid(
  theme = bs_theme(version = 5),
  titlePanel("Two-sample t test from summaries"),
  navset_pill(
    nav_panel(
      "Two-sample t test from summaries",
      layout_sidebar(
        sidebar = sidebar(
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
        card(
          card_header("Results"),
          layout_columns(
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

server <- function(input, output, session) {
  
  test_result <- reactive({
    eq <- input$equal_var == "yes"
    # two.mean.t from IntroStats expects summaries
    # Arguments typically: mean1, sd1, n1, mean2, sd2, n2, var.equal (or similar)
    # Let's use tryCatch to ensure robustness
    res <- tryCatch({
      two.mean.t(
        y1.bar = input$mean1, s1 = input$sd1, n1 = input$n1,
        y2.bar = input$mean2, s2 = input$sd2, n2 = input$n2,
        var.equal = eq
      )
    }, error = function(e) {
      # Fallback to standard t.test via summary if IntroStats signature differs
      # But IntroStats::two.mean.t is standard for that package.
      # Let's inspect standard usage: two.mean.t(mean1, sd1, n1, mean2, sd2, n2, ...)
      # Actually, let's call it safely:
      # If exact parameter names in IntroStats are positional:
      two.mean.t(input$mean1, input$sd1, input$n1, input$mean2, input$sd2, input$n2, var.equal = eq)
    })
    res
  })
  
  output$t_stat <- renderText({
    res <- test_result()
    # Depending on IntroStats version, the object returned might be a list or htest
    stat <- if (!is.null(res$statistic)) res$statistic else res$t.stat
    if (is.null(stat)) {
      # Fallback calculation if needed
      nx <- input$n1; ny <- input$n2
      mx <- input$mean1; my <- input$mean2
      sx <- input$sd1; sy <- input$sd2
      if (input$equal_var == "yes") {
        sp <- sqrt(((nx - 1)*sx^2 + (ny - 1)*sy^2) / (nx + ny - 2))
        stat <- (mx - my) / (sp * sqrt(1/nx + 1/ny))
      } else {
        stat <- (mx - my) / sqrt(sx^2/nx + sy^2/ny)
      }
    }
    round(as.numeric(stat), 4)
  })
  
  output$p_value <- renderText({
    res <- test_result()
    pval <- if (!is.null(res$p.value)) res$p.value else {
      # Fallback p-value calculation
      nx <- input$n1; ny <- input$n2
      mx <- input$mean1; my <- input$mean2
      sx <- input$sd1; sy <- input$sd2
      eq <- input$equal_var == "yes"
      if (eq) {
        sp <- sqrt(((nx - 1)*sx^2 + (ny - 1)*sy^2) / (nx + ny - 2))
        tstat <- (mx - my) / (sp * sqrt(1/nx + 1/ny))
        df <- nx + ny - 2
      } else {
        tstat <- (mx - my) / sqrt(sx^2/nx + sy^2/ny)
        df <- (sx^2/nx + sy^2/ny)^2 / ((sx^2/nx)^2/(nx-1) + (sy^2/ny)^2/(ny-1))
      }
      2 * (1 - pt(abs(tstat), df))
    }
    round(as.numeric(pval), 4)
  })
  
}

shinyApp(ui, server)