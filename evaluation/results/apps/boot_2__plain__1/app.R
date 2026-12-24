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
    card_header("Results"),
    layout_column_wrap(
      width = 1/2,
      value_box(
        title = "Lower Limit",
        value = textOutput("lower")
      ),
      value_box(
        title = "Upper Limit",
        value = textOutput("upper")
      )
    )
  )
)

server <- function(input, output, session) {
  
  ratio_stat <- function(d, w) {
    sum(d$x * w) / sum(d$u * w)
  }
  
  ci_result <- reactive({
    req(input$conf_level)
    
    # city data from boot package has columns 'x' and 'u'
    data(city, package = "boot")
    
    # Calculate ABC confidence interval
    # abc.ci requires a statistic function that takes data and weights
    res <- tryCatch({
      abc.ci(data = city, statistic = ratio_stat, conf = input$conf_level)
    }, error = function(e) {
      NULL
    })
    
    if (!is.null(res) && length(res) >= 5) {
      # abc.ci returns c(conf, lower, upper) or similar structure depending on version,
      # usually the last two elements are the lower and upper bounds.
      # Specifically, structure is: [conf, lower, upper] for standard output, 
      # or a vector where the last two values are the limits.
      # Let's extract the last two elements safely.
      n_elem <- length(res)
      c(lower = res[n_elem - 1], upper = res[n_elem])
    } else {
      c(lower = NA, upper = NA)
    }
  })
  
  output$lower <- renderText({
    val <- ci_result()["lower"]
    if (is.na(val)) "N/A" else round(val, 4)
  })
  
  output$upper <- renderText({
    val <- ci_result()["upper"]
    if (is.na(val)) "N/A" else round(val, 4)
  })
}

shinyApp(ui = ui, server = server)