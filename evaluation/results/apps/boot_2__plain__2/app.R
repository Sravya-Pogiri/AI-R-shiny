library(shiny)
library(bslib)
library(boot)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "flatly"),
  titlePanel("ABC confidence interval for a ratio"),
  sidebarLayout(
    sidebarPanel(
      numericInput(
        inputId = "conf_level",
        label = "Confidence Level",
        value = 0.95,
        min = 0.01,
        max = 0.99,
        step = 0.01
      )
    ),
    mainPanel(
      card(
        card_header("Lower Limit"),
        card_body(
          textOutput("lower")
        )
      ),
      card(
        card_header("Upper Limit"),
        card_body(
          textOutput("upper")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  abc_results <- reactive({
    ratio_statistic <- function(d, w) {
      sum(d$x * w) / sum(d$u * w)
    }
    
    ci <- abc.ci(
      city, 
      ratio_statistic, 
      conf = input$conf_level
    )
    
    # abc.ci returns c(inf, low, up) or similar depending on output, 
    # but standard structure for simple CI is typically c(point, lower, upper) or just c(lower, upper).
    # Let's extract safely based on standard boot::abc.ci structure.
    # abc.ci returns a vector of length 2 (lower, upper) or length 3 (conf, lower, upper).
    # Actually, abc.ci returns the confidence limits directly as a vector of length 2.
    
    as.numeric(ci)
  })
  
  output$lower <- renderText({
    res <- abc_results()
    # abc.ci returns lower and upper as the last elements or a length 2 vector
    lower_val <- res[length(res) - 1]
    round(lower_val, 4)
  })
  
  output$upper <- renderText({
    res <- abc_results()
    upper_val <- res[length(res)]
    round(upper_val, 4)
  })
}

shinyApp(ui = ui, server = server)