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
  
  ratio_stat <- function(data, indices) {
    d <- data[indices, ]
    sum(d$x) / sum(d$u)
  }
  
  abc_results <- reactive({
    req(input$conf_level)
    
    # city dataset from boot package
    data(city)
    
    # Calculate bootstrap object needed for abc.ci
    b_res <- boot(city, ratio_stat, R = 999)
    
    # abc.ci requires conf to be specified as a fraction (e.g., 0.95)
    # wrapped in tryCatch in case extreme values cause convergence issues
    res <- tryCatch({
      abc.ci(city, ratio_stat, conf = input$conf_level)
    }, error = function(e) {
      c(NA, NA)
    })
    
    # abc.ci returns [conf, lower, upper] or similar structure, 
    # usually the last two elements are the lower and upper bounds.
    # Specifically, abc.ci returns a vector of length 3: (conf, lower, upper)
    if (length(res) >= 3) {
      c(lower = res[2], upper = res[3])
    } else {
      c(lower = NA, upper = NA)
    }
  })
  
  output$lower <- renderText({
    vals <- abc_results()
    if (is.na(vals["lower"])) {
      "N/A"
    } else {
      round(vals["lower"], 4)
    }
  })
  
  output$upper <- renderText({
    vals <- abc_results()
    if (is.na(vals["upper"])) {
      "N/A"
    } else {
      round(vals["upper"], 4)
    }
  })
}

shinyApp(ui = ui, server = server)