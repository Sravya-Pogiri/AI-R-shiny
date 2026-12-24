library(shiny)
library(bslib)
library(boot)

ui <- page_sidebar(
  title = "ABC Confidence Interval for a Ratio",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Settings",
    numericInput("conf_level", "Confidence Level", value = 0.95, min = 0.50, max = 0.99, step = 0.01),
    helpText("Calculates nonparametric ABC confidence intervals using boot::abc.ci on the boot::city dataset for the ratio sum(x) / sum(u).")
  ),
  card(
    card_header("ABC Confidence Interval Results"),
    layout_columns(
      col_widths = c(6, 6),
      value_box(
        title = "Lower Bound",
        value = textOutput("lower"),
        theme = "primary"
      ),
      value_box(
        title = "Upper Bound",
        value = textOutput("upper"),
        theme = "info"
      )
    )
  )
)

server <- function(input, output, session) {
  
  ratio_statistic <- function(data, w) {
    sum_x <- sum(data[, 1] * w)
    sum_u <- sum(data[, 2] * w)
    sum_x / sum_u
  }
  
  abc_result <- reactive({
    req(input$conf_level)
    validate(
      need(input$conf_level > 0 && input$conf_level < 1, "Confidence level must be between 0 and 1.")
    )
    
    # city dataset is available in boot package
    data("city", package = "boot")
    
    res <- boot::abc.ci(
      data = city,
      statistic = ratio_statistic,
      conf = input$conf_level
    )
    res
  })
  
  output$lower <- renderText({
    res <- abc_result()
    req(res)
    # abc.ci returns c(conf, lower, upper) when conf is a scalar
    sprintf("%.4f", res[2])
  })
  
  output$upper <- renderText({
    res <- abc_result()
    req(res)
    sprintf("%.4f", res[3])
  })
}

shinyApp(ui = ui, server = server)