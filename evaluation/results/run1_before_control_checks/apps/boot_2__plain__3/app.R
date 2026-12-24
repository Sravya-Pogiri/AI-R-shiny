library(shiny)
library(bslib)
library(boot)

ui <- page_sidebar(
  title = "ABC Confidence Interval",
  sidebar = sidebar(
    numericInput(
      inputId = "conf_level",
      label = "Confidence Level",
      value = 0.95,
      min = 0.01,
      max = 0.99,
      step = 0.01
    )
  ),
  navset_card_tab(
    nav_panel(
      title = "ABC confidence interval for a ratio",
      layout_columns(
        col_widths = c(6, 6),
        card(
          card_header("Lower Limit"),
          textOutput("lower")
        ),
        card(
          card_header("Upper Limit"),
          textOutput("upper")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  abc_results <- reactive({
    ratio_statistic <- function(d, i) {
      sum(d$x[i]) / sum(d$u[i])
    }
    
    # Calculate bootstrap object needed for abc.ci
    b_out <- boot(city, ratio_statistic, R = 999)
    
    # Compute ABC confidence interval
    ci <- abc.ci(city, ratio_statistic, conf = input$conf_level)
    
    # abc.ci returns [conf, lower, upper] or similar structure, 
    # typically the interval is the last two elements
    if (!is.null(ci)) {
      return(ci[2:3])
    } else {
      return(c(NA, NA))
    }
  })
  
  output$lower <- renderText({
    res <- abc_results()
    round(res[1], 4)
  })
  
  output$upper <- renderText({
    res <- abc_results()
    round(res[2], 4)
  })
}

shinyApp(ui = ui, server = server)