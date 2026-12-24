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
    formula_str <- sprintf("Surv(time, cens) ~ %s", input$marker)
    formula_obj <- as.formula(formula_str)
    
    maxstat.test(
      formula_obj,
      data = DLBCL,
      smethod = "LogRank",
      pmethod = input$pmethod
    )
  })
  
  output$cutpoint <- renderText({
    res <- maxstat_res()
    cp <- res$estimate
    sprintf("%.4f", cp)
  })
  
  output$p_value <- renderText({
    res <- maxstat_res()
    pval <- res$p.value
    sprintf("%.4f", pval)
  })
  
  output$main_plot <- renderPlot({
    res <- maxstat_res()
    plot(res)
  })
}

shinyApp(ui, server)