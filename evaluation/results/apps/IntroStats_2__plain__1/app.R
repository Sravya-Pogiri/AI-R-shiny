library(shiny)
library(bslib)
library(IntroStats)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "bootstrap"),
  title = "Two Proportions Analysis",
  
  navset_card_underline(
    nav_panel(
      title = "Two proportions",
      layout_sidebar(
        sidebar = sidebar(
          numericInput("r1", "Group 1 Responders (r1):", value = 15),
          numericInput("n1", "Group 1 Sample Size (n1):", value = 50),
          numericInput("r2", "Group 2 Responders (r2):", value = 25),
          numericInput("n2", "Group 2 Sample Size (n2):", value = 50),
          numericInput("conf_level", "Confidence Level:", value = 0.95, min = 0.5, max = 0.99, step = 0.01)
        ),
        card(
          card_header("Results"),
          layout_column_wrap(
            width = 1/2,
            value_box(
              title = "Chi-Square Statistic (with correction)",
              value = textOutput("chisq"),
              theme = "primary"
            ),
            value_box(
              title = "Group 1 Wilson CI Lower Limit",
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
  
  chi_res <- reactive({
    req(input$r1, input$n1, input$r2, input$n2)
    tryCatch({
      chisq.two.p(input$r1, input$n1, input$r2, input$n2)
    }, error = function(e) {
      NULL
    })
  })
  
  ci_res <- reactive({
    req(input$r1, input$n1, input$conf_level)
    tryCatch({
      ci.p(input$r1, input$n1, conf.level = input$conf_level)
    }, error = function(e) {
      NULL
    })
  })
  
  output$chisq <- renderText({
    res <- chi_res()
    if (is.null(res)) return("N/A")
    stat <- res$statistic
    if (is.null(stat)) return("N/A")
    round(as.numeric(stat), 4)
  })
  
  output$ci_lower <- renderText({
    res <- ci_res()
    if (is.null(res)) return("N/A")
    lower_val <- res$lower
    if (is.null(lower_val)) return("N/A")
    round(as.numeric(lower_val), 4)
  })
}

shinyApp(ui = ui, server = server)