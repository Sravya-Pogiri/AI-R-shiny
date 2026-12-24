library(shiny)
library(bslib)
library(survival)
library(maxstat)

data(DLBCL, package = "maxstat")

ui <- page_sidebar(
  title = "Survival cutpoint finder",
  sidebar = sidebar(
    selectInput("marker", "Marker:", choices = c("MGE", "IPI"), selected = "MGE"),
    selectInput("pmethod", "P-value method:", choices = c("Lau92", "Lau94", "HL"), selected = "Lau92")
  ),
  card(
    card_header("Maximal Selected Log-Rank Statistics"),
    layout_column_wrap(
      width = 1/2,
      value_box(
        title = "Estimated Cutpoint",
        value = textOutput("cutpoint"),
        theme = "primary"
      ),
      value_box(
        title = "P-value",
        value = textOutput("p_value"),
        theme = "info"
      )
    ),
    plotOutput("main_plot")
  )
)

server <- function(input, output, session) {
  
  maxstat_res <- reactive({
    req(input$marker, input$pmethod)
    formula_str <- paste("Surv(time, cens) ~", input$marker)
    maxstat.test(
      as.formula(formula_str),
      data = DLBCL,
      pmethod = input$pmethod
    )
  })
  
  output$cutpoint <- renderText({
    res <- maxstat_res()
    val <- res$estimate
    format(round(val, 4), nsmall = 4)
  })
  
  output$p_value <- renderText({
    res <- maxstat_res()
    val <- res$p.value
    format(round(val, 4), nsmall = 4)
  })
  
  output$main_plot <- renderPlot({
    res <- maxstat_res()
    plot(res, xlab = input$marker, ylab = "Survival")
  })
}

shinyApp(ui, server)