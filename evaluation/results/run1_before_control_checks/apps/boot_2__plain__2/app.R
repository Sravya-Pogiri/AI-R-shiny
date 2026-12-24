library(shiny)
library(bslib)
library(boot)

ui <- page_sidebar(
  title = "ABC Confidence Interval for a Ratio",
  sidebar = sidebar(
    numericInput(
      inputId = "conf_level",
      label = "Confidence Level",
      value = 0.95,
      min = 0.50,
      max = 0.99,
      step = 0.01
    )
  ),
  card(
    card_header("ABC Confidence Interval Limits"),
    layout_column_wrap(
      width = 1/2,
      value_box(
        title = "Lower Limit",
        value = textOutput("lower", inline = TRUE)
      ),
      value_box(
        title = "Upper Limit",
        value = textOutput("upper", inline = TRUE)
      )
    )
  )
)

server <- function(input, output, session) {
  
  abc_results <- reactive({
    data(city, package = "boot")
    
    ratio_stat <- function(d, indices) {
      sum(d[indices, 1]) / sum(d[indices, 2])
    }
    
    # Calculate initial bootstrap objects needed for abc.ci
    city.boot <- boot(city, ratio_stat, R = 999)
    
    # Compute ABC confidence interval
    conf <- input$conf_level
    if (is.null(conf) || is.na(conf)) conf <- 0.95
    
    # abc.ci expects confidence level specified as a percentile (e.g., 0.95)
    ci <- abc.ci(city, ratio_stat, conf = conf)
    
    # abc.ci typically returns [alpha, lower, upper] or similar structure
    # We want the lower and upper limits
    if (length(ci) >= 3) {
      return(c(lower = ci[2], upper = ci[3]))
    } else {
      return(c(lower = NA_real_, upper = NA_real_))
    }
  })
  
  output$lower <- renderText({
    res <- abc_results()
    round(res["lower"], 4)
  })
  
  output$upper <- renderText({
    res <- abc_results()
    round(res["upper"], 4)
  })
}

shinyApp(ui = ui, server = server)