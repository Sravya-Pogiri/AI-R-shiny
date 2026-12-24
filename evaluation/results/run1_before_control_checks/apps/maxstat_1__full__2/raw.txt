library(shiny)
library(bslib)
library(survival)
library(maxstat)

ui <- page_sidebar(
  title = "Survival Cutpoint Finder (maxstat)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Analysis Settings",
    selectInput("marker", "Prognostic Marker", choices = c("MGE", "IPI"), selected = "MGE"),
    selectInput("pmethod", "P-value Approximation", choices = c("Lau92", "Lau94", "HL"), selected = "Lau92"),
    helpText("Select a marker and p-value approximation method. Results and plot update automatically.")
  ),
  layout_columns(
    col_widths = c(12),
    card(
      card_header("Maximally Selected Rank Statistics Results"),
      layout_columns(
        col_widths = c(6, 6),
        value_box(
          title = "Estimated Cutpoint",
          value = textOutput("cutpoint"),
          theme = "primary",
          showcase = bsicons::bs_icon("scissors")
        ),
        value_box(
          title = "P-Value",
          value = textOutput("p_value"),
          theme = "info",
          showcase = bsicons::bs_icon("graph-up")
        )
      )
    ),
    card(
      card_header("Maxstat Plot"),
      full_screen = TRUE,
      plotOutput("main_plot", height = "500px")
    )
  )
)

server <- function(input, output, session) {
  
  # Reactive execution of maxstat.test using DLBCL dataset and inputs
  mstat_result <- reactive({
    req(input$marker, input$pmethod)
    
    # Construct formula dynamically based on selected marker
    fml <- as.formula(paste("Surv(time, cens) ~", input$marker))
    
    # Call maxstat.test using the DLBCL dataset from survival/maxstat
    tryCatch({
      maxstat::maxstat.test(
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
  
  # Output: Estimated cutpoint (rounded to 4 decimal places, strictly number inside textOutput)
  output$cutpoint <- renderText({
    res <- mstat_result()
    req(res)
    est <- res$estimate
    if (is.null(est)) {
      return("N/A")
    }
    format(round(as.numeric(est), 4), nsmall = 4)
  })
  
  # Output: P-value (rounded to 4 decimal places, strictly number inside textOutput)
  output$p_value <- renderText({
    res <- mstat_result()
    req(res)
    pval <- res$p.value
    if (is.null(pval)) {
      return("N/A")
    }
    format(round(as.numeric(pval), 4), nsmall = 4)
  })
  
  # Output: Main plot (base R plot.maxtest method called inside renderPlot)
  output$main_plot <- renderPlot({
    res <- mstat_result()
    req(res)
    plot(res)
  }, res = 96)
  
}

shinyApp(ui = ui, server = server)