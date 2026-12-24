library(shiny)
library(bslib)
library(boot)

ui <- page_sidebar(
  title = "ABC Confidence Interval for a Ratio",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Settings",
    numericInput("conf_level", "Confidence Level", value = 0.95, min = 0.01, max = 0.99, step = 0.01),
    helpText("Calculates non-parametric ABC confidence intervals using the boot::city dataset.")
  ),
  card(
    card_header("ABC Confidence Interval Limits for the Ratio sum(x) / sum(u)"),
    card_body(
      layout_columns(
        col_widths = c(6, 6),
        value_box(
          title = "Lower Limit",
          value = textOutput("lower"),
          showcase = bsicons::bs_icon("arrow-down-right"),
          theme = "primary"
        ),
        value_box(
          title = "Upper Limit",
          value = textOutput("upper"),
          showcase = bsicons::bs_icon("arrow-up-right"),
          theme = "success"
        )
      )
    )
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
    
    # city dataset is available in boot package
    data(city, package = "boot")
    
    # boot::abc.ci call for the ratio statistic
    # WARNING: boot::abc.ci signature uses: abc.ci(data, statistic, index = 1, strata = rep(1, n), conf = 0.95, eps = 0.001/n, ...)
    res <- boot::abc.ci(city, ratio_statistic, conf = input$conf_level)
    res
  })
  
  output$lower <- renderText({
    res <- abc_result()
    req(length(res) >= 2)
    # If conf is scalar, abc.ci returns c(conf, lower, upper)
    sprintf("%.4f", res[2])
  })
  
  output$upper <- renderText({
    res <- abc_result()
    req(length(res) >= 3)
    sprintf("%.4f", res[3])
  })
}

shinyApp(ui = ui, server = server)