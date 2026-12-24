library(shiny)
library(bslib)
library(boot)

ui <- page_sidebar(
  title = "ABC Confidence Interval for a Ratio",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Settings",
    numericInput("conf_level", "Confidence Level", value = 0.95, min = 0.50, max = 0.99, step = 0.01),
    helpText("Calculated using boot::abc.ci on the boot::city dataset for the ratio sum(x) / sum(u).")
  ),
  card(
    card_header("ABC Confidence Interval Results"),
    layout_column_wrap(
      width = 1/2,
      value_box(
        title = "Lower Limit",
        value = textOutput("lower"),
        theme = "primary"
      ),
      value_box(
        title = "Upper Limit",
        value = textOutput("upper"),
        theme = "secondary"
      )
    )
  )
)

server <- function(input, output, session) {
  
  ratio_statistic <- function(data, w) {
    sum(data$x * w) / sum(data$u * w)
  }
  
  abc_result <- reactive({
    req(input$conf_level)
    validate(
      need(input$conf_level > 0 && input$conf_level < 1, "Confidence level must be between 0 and 1.")
    )
    
    # city dataset from boot package has columns x and u
    data("city", package = "boot")
    
    res <- boot::abc.ci(
      data = city,
      statistic = ratio_statistic,
      conf = input$conf_level
    )
    
    # abc.ci returns [conf, lower, upper] when single conf is given
    if (length(input$conf_level) == 1L) {
      return(res)
    } else {
      return(res[1, ])
    }
  })
  
  output$lower <- renderText({
    res <- abc_result()
    req(length(res) >= 2)
    sprintf("%.4f", res[2])
  })
  
  output$upper <- renderText({
    res <- abc_result()
    req(length(res) >= 3)
    sprintf("%.4f", res[3])
  })
  
}

shinyApp(ui = ui, server = server)