library(shiny)
library(bslib)
library(boot)

ui <- page_sidebar(
  title = "ABC Confidence Interval for a Ratio",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Parameters",
    numericInput("conf_level", "Confidence Level", value = 0.95, min = 0.50, max = 0.99, step = 0.01),
    helpText("Computes the nonparametric ABC confidence interval for the ratio sum(x) / sum(u) using the boot::city dataset.")
  ),
  card(
    card_header("ABC Confidence Interval Results"),
    layout_column_wrap(
      width = "100%",
      value_box(
        title = "Lower Limit",
        value = textOutput("lower"),
        theme = "primary",
        showcase = bsicons::bs_icon("arrow-down-square")
      ),
      value_box(
        title = "Upper Limit",
        value = textOutput("upper"),
        theme = "success",
        showcase = bsicons::bs_icon("arrow-up-square")
      )
    )
  )
)

server <- function(input, output, session) {
  
  ratio_statistic <- function(d, w) {
    sum(d[, 1] * w) / sum(d[, 2] * w)
  }
  
  abc_result <- reactive({
    req(input$conf_level)
    validate(
      need(input$conf_level > 0 && input$conf_level < 1, "Confidence level must be between 0 and 1.")
    )
    
    boot::abc.ci(
      data = boot::city,
      statistic = ratio_statistic,
      conf = input$conf_level
    )
  })
  
  output$lower <- renderText({
    res <- abc_result()
    # abc.ci returns c(conf, lower, upper) when conf is a scalar
    round(res[2], 4)
  })
  
  output$upper <- renderText({
    res <- abc_result()
    round(res[3], 4)
  })
  
}

shinyApp(ui = ui, server = server)