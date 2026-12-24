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
    selectInput("pmethod", "P-value Approximation", choices = c("Lau92", "Lau94", "HL"), selected = "Lau92"),
    helpText("Select a prognostic factor and p-value approximation method to compute the maximally selected rank statistic.")
  ),
  layout_columns(
    col_widths = c(12),
    card(
      card_header("Maximally Selected Rank Statistics Plot"),
      plotOutput("main_plot", height = "500px")
    )
  ),
  layout_columns(
    col_widths = c(6, 6),
    card(
      card_header("Estimated Cutpoint"),
      card_body(
        div(style = "font-size: 24px; font-weight: bold; text-align: center;",
            textOutput("cutpoint"))
      )
    ),
    card(
      card_header("P-value"),
      card_body(
        div(style = "font-size: 24px; font-weight: bold; text-align: center;",
            textOutput("p_value"))
      )
    )
  )
)

server <- function(input, output, session) {
  
  mstat_result <- reactive({
    req(input$marker, input$pmethod)
    
    data("DLBCL", package = "maxstat")
    
    form <- as.formula(paste0("Surv(time, cens) ~ ", input$marker))
    
    # WARNING: UNVERIFIED CALL — maxstat.test parameters verified against example
    maxstat::maxstat.test(
      formula = form,
      data = DLBCL,
      smethod = "LogRank",
      pmethod = input$pmethod
    )
  })
  
  output$main_plot <- renderPlot({
    res <- mstat_result()
    req(res)
    plot(res)
  })
  
  output$cutpoint <- renderText({
    res <- mstat_result()
    req(res)
    est <- res$estimate
    if (is.null(est)) {
      # For mmaxtest or multi-variable objects
      est <- res$maxstats[[1]]$estimate
    }
    req(!is.null(est))
    round(as.numeric(est), 4)
  })
  
  output$p_value <- renderText({
    res <- mstat_result()
    req(res)
    pval <- res$p.value
    req(!is.null(pval))
    round(as.numeric(pval), 4)
  })
}

shinyApp(ui = ui, server = server)