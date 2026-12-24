library(shiny)
library(bslib)
library(survival)
library(maxstat)

data(DLBCL, package = "maxstat")

ui <- page_sidebar(
  title = "Survival cutpoint finder",
  sidebar = sidebar(
    selectInput("marker", "Marker", choices = c("MGE", "IPI"), selected = "MGE"),
    selectInput("pmethod", "p-value method", choices = c("Lau92", "Lau94", "HL"), selected = "Lau92")
  ),
  card(
    card_header("Maximally Selected Rank Statistics"),
    plotOutput("main_plot"),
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
    )
  )
)

server <- function(input, output, session) {
  
  res <- reactive({
    formula_str <- paste0("Surv(time, cens) ~ ", input$marker)
    maxstat.test(
      as.formula(formula_str),
      data = DLBCL,
      smethod = "LogRank",
      pmethod = input$pmethod
    )
  })
  
  output$main_plot <- renderPlot({
    plot(res())
  })
  
  output$cutpoint <- renderText({
    cp <- res()$estimate
    format(round(cp, 4), nsmall = 4, trim = TRUE)
  })
  
  output$p_value <- renderText({
    pval <- res()$p.value
    format(round(pval, 4), nsmall = 4, trim = TRUE)
  })
}

shinyApp(ui = ui, server = server)