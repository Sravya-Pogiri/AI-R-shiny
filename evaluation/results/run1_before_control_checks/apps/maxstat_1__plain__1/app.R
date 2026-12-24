library(shiny)
library(bslib)
library(survival)
library(maxstat)

data(DLBCL, package = "maxstat")

ui <- page_sidebar(
  title = "Survival cutpoint finder",
  sidebar = sidebar(
    selectInput("marker", "Marker", choices = c("MGE", "IPI"), selected = "MGE"),
    selectInput("pmethod", "P-value method", choices = c("Lau92", "Lau94", "HL"), selected = "Lau92")
  ),
  card(
    card_header("Maximally Selected Rank Statistics"),
    layout_column_wrap(
      width = 1/2,
      value_box(
        title = "Estimated Cutpoint",
        value = textOutput("cutpoint", container = span),
        theme = "primary"
      ),
      value_box(
        title = "P-value",
        value = textOutput("p_value", container = span),
        theme = "info"
      )
    ),
    plotOutput("main_plot")
  )
)

server <- function(input, output, session) {
  
  maxstat_res <- reactive({
    formula <- Surv(time, cens) ~ DLBCL[[input$marker]]
    maxstat.test(formula, data = DLBCL, pmethod = input$pmethod)
  })
  
  output$cutpoint <- renderText({
    res <- maxstat_res()
    round(res$estimate, 4)
  })
  
  output$p_value <- renderText({
    res <- maxstat_res()
    round(res$p.value, 4)
  })
  
  output$main_plot <- renderPlot({
    res <- maxstat_res()
    plot(res, xlab = paste(input$marker, "value"), ylab = "Standardized log-rank statistic")
  })
  
}

shinyApp(ui = ui, server = server)