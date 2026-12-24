library(shiny)
library(bslib)
library(survival)
library(maxstat)

ui <- page_sidebar(
  title = "Survival cutpoint finder",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Controls",
    selectInput("marker", "Marker", choices = c("MGE", "IPI"), selected = "MGE"),
    selectInput("pmethod", "P-value Approximation", choices = c("Lau92", "Lau94", "HL"), selected = "Lau92")
  ),
  layout_columns(
    col_widths = c(4, 8),
    card(
      card_header("Maxstat Results"),
      div(
        class = "p-3",
        tags$b("Estimated Cutpoint:"),
        verbatimTextOutput("cutpoint", placeholder = FALSE),
        tags$br(),
        tags$b("P-value:"),
        verbatimTextOutput("p_value", placeholder = FALSE)
      )
    ),
    card(
      card_header("Maximally Selected Rank Statistics Plot"),
      full_screen = TRUE,
      plotOutput("main_plot", height = "500px")
    )
  )
)

server <- function(input, output, session) {
  
  mstat_result <- reactive({
    req(input$marker, input$pmethod)
    
    data("DLBCL", package = "maxstat")
    
    f <- as.formula(paste0("Surv(time, cens) ~ ", input$marker))
    
    maxstat.test(
      formula = f,
      data = DLBCL,
      smethod = "LogRank",
      pmethod = input$pmethod
    )
  })
  
  output$cutpoint <- renderText({
    res <- mstat_result()
    est <- res$estimate
    if (is.null(est)) {
      "N/A"
    } else {
      format(round(as.numeric(est), 4), nsmall = 4)
    }
  })
  
  output$p_value <- renderText({
    res <- mstat_result()
    pval <- res$p.value
    if (is.null(pval)) {
      "N/A"
    } else {
      format(round(as.numeric(pval), 4), nsmall = 4)
    }
  })
  
  output$main_plot <- renderPlot({
    res <- mstat_result()
    plot(res)
  }, res = 96)
  
}

shinyApp(ui = ui, server = server)