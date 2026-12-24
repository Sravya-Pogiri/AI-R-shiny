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
        
        layout_column_wrap(
          width = 1/2,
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
  
  chi_res <- reactive({
    req(input$n1 > 0, input$n2 > 0)
    tryCatch({
      chisq.two.p(input$r1, input$n1, input$r2, input$n2)
    }, error = function(e) {
      NULL
    })
  })
  
  ci_res <- reactive({
    req(input$n1 > 0)
    tryCatch({
      ci.p(input$r1, input$n1, conf.level = input$conf_level)
    }, error = function(e) {
      NULL
    })
  })
  
  output$chisq <- renderText({
    res <- chi_res()
    if (is.null(res)) return("NA")
    
    # Extract chi-square statistic with continuity correction
    stat_val <- if (!is.null(res$statistic)) {
      res$statistic
    } else if (!is.null(res$chi.squared)) {
      res$chi.squared
    } else {
      unlist(res)[1]
    }
    
    round(as.numeric(stat_val), 4)
  })
  
  output$ci_lower <- renderText({
    res <- ci_res()
    if (is.null(res)) return("NA")
    
    # Extract lower limit of the Wilson Score confidence interval
    lower_val <- if (!is.null(res$lower)) {
      res$lower
    } else if (!is.null(res$conf.int)) {
      res$conf.int[1]
    } else {
      unlist(res)[1]
    }
    
    round(as.numeric(lower_val), 4)
  })
}

shinyApp(ui = ui, server = server)