library(shiny)
library(bslib)
library(boot)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "flatly"),
  titlePanel("ABC Confidence Interval for a Ratio"),
  navset_tab(
    nav_panel(
      "ABC confidence interval for a ratio",
      layout_sidebar(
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
  ratio_fun <- function(d, i) {
    sum(d[i, 1]) / sum(d[i, 2])
  }
  
  abc_res <- reactive({
    req(input$conf_level)
    b_out <- boot(city, ratio_fun, R = 999)
    ci <- abc.ci(city, ratio_fun, conf = input$conf_level)
    # abc.ci returns [conf, lower, upper] or [lower, upper] depending on version/args, 
    # typically a vector of length 3: (conf, lower, upper).
    # We want the lower and upper limits.
    if (length(ci) >= 3) {
      c(ci[2], ci[3])
    } else {
      c(ci[1], ci[2])
    }
  })
  
  output$lower <- renderText({
    res <- abc_res()
    round(res[1], 4)
  })
  
  output$upper <- renderText({
    res <- abc_res()
    round(res[2], 4)
  })
}

shinyApp(ui = ui, server = server)