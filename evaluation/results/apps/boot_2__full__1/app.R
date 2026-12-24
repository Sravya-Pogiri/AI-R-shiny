library(shiny)
library(bslib)
library(boot)

ui <- page_sidebar(
  title = "ABC Confidence Interval for a Ratio",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Settings",
    numericInput("conf_level", "Confidence Level", value = 0.95, min = 0.50, max = 0.99, step = 0.01),
    helpText("Calculates nonparametric ABC confidence intervals using boot::abc.ci on the boot::city dataset.")
  ),
  card(
    card_header("ABC Confidence Interval Results"),
    card_body(
      layout_column_wrap(
        width = "250px",
        value_box(
          title = "Lower Limit",
          value = textOutput("lower"),
          theme = "primary"
        ),
        value_box(
          title = "Upper Limit",
          value = textOutput("upper"),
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
    
    tryCatch({
      boot::abc.ci(city, ratio_statistic, conf = input$conf_level)
    }, error = function(e) {
      NULL
    })
  })
  
  output$lower <- renderText({
    res <- abc_result()
    req(res)
    if (length(res) >= 2) {
      sprintf("%.4f", res[2])
    } else {
      "N/A"
    }
  })
  
  output$upper <- renderText({
    res <- abc_result()
    req(res)
    if (length(res) >= 3) {
      sprintf("%.4f", res[3])
    } else {
      "N/A"
    }
  })
}

shinyApp(ui = ui, server = server)