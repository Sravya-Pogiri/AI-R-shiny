library(shiny)
library(bslib)
library(boot)

ui <- page_sidebar(
  title = "ABC Confidence Interval for a Ratio",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Parameters",
    numericInput("conf_level", "Confidence Level", value = 0.95, min = 0.50, max = 0.99, step = 0.01),
    helpText("Calculates nonparametric ABC confidence intervals for the ratio sum(x) / sum(u) using the boot::city dataset.")
  ),
  card(
    card_header("ABC Confidence Interval Results"),
    layout_column_wrap(
      width = "1/2",
      value_box(
        title = "Lower Bound",
        value = textOutput("lower"),
        showcase = bsicons::bs_icon("arrow-down-right"),
        theme = "primary"
      ),
      value_box(
        title = "Upper Bound",
        value = textOutput("upper"),
        showcase = bsicons::bs_icon("arrow-up-right"),
        theme = "success"
      )
    ),
    card_footer("Results update automatically based on the selected confidence level.")
  )
)

server <- function(input, output, session) {
  
  ratio_statistic <- function(data, w) {
    sum(data[, 1] * w) / sum(data[, 2] * w)
  }
  
  abc_result <- reactive({
    req(input$conf_level)
    validate(
      need(input$conf_level > 0 && input$conf_level < 1, "Confidence level must be between 0 and 1.")
    )
    
    boot::abc.ci(
      data = city,
      statistic = ratio_statistic,
      conf = input$conf_level
    )
  })
  
  output$lower <- renderText({
    res <- abc_result()
    # abc.ci returns a vector (conf, lower, upper) when length(conf) == 1
    sprintf("%.4f", res[2])
  })
  
  output$upper <- renderText({
    res <- abc_result()
    sprintf("%.4f", res[3])
  })
}

shinyApp(ui = ui, server = server)