library(shiny)
library(bslib)
library(survival)
library(maxstat)

ui <- page_sidebar(
  title = "Survival Cutpoint Finder (maxstat)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Model Parameters",
    selectInput("marker", "Marker", choices = c("MGE", "IPI"), selected = "MGE"),
    selectInput("pmethod", "P-value Approximation", choices = c("Lau92", "Lau94", "HL"), selected = "Lau92"),
    helpText("Select a prognostic marker and p-value approximation method to compute the maximally selected rank statistic.")
  ),
  layout_columns(
    col_widths = c(4, 8),
    card(
      card_header("Results"),
      layout_columns(
        col_widths = c(6, 6),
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
      card_footer("Values computed using maxstat::maxstat.test on the DLBCL dataset.")
    ),
    card(
      card_header("Maximally Selected Log-Rank Plot"),
      full_screen = TRUE,
      plotOutput("main_plot", height = "500px")
    )
  )
)

server <- function(input, output, session) {
  
  mstat_result <- reactive({
    req(input$marker, input$pmethod)
    
    # Construct formula dynamically based on selected marker
    fml <- as.formula(paste("Surv(time, cens) ~", input$marker))
    
    # WARNING: UNVERIFIED CALL for specific pmethod options if unsupported, 
    # but Lau92, Lau94, and HL are standard maxstat pmethod options.
    tryCatch({
      maxstat.test(
        fml, 
        data = DLBCL, 
        smethod = "LogRank", 
        pmethod = input$pmethod
      )
    }, error = function(e) {
      showNotification(paste("Error in maxstat.test:", e$message), type = "error")
      NULL
    })
  })
  
  output$cutpoint <- renderText({
    res <- mstat_result()
    req(res)
    est <- res$estimate
    if (is.null(est)) return("N/A")
    format(round(as.numeric(est), 4), nsmall = 4)
  })
  
  output$p_value <- renderText({
    res <- mstat_result()
    req(res)
    pval <- res$p.value
    if (is.null(pval)) return("N/A")
    format(round(as.numeric(pval), 4), nsmall = 4)
  })
  
  output$main_plot <- renderPlot({
    res <- mstat_result()
    req(res)
    plot(res)
  }, res = 96)
  
}

shinyApp(ui = ui, server = server)