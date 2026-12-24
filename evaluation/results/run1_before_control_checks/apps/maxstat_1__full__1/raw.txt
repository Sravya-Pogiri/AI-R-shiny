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
    hr(),
    helpText("Select a prognostic marker and p-value approximation method from the DLBCL dataset to find the optimal survival cutpoint.")
  ),
  card(
    card_header("Model Summary & Statistics"),
    layout_columns(
      col_widths = c(6, 6),
      value_box(
        title = "Estimated Cutpoint",
        value = textOutput("cutpoint"),
        showcase = bsicons::bs_icon("scissors"),
        theme = "primary"
      ),
      value_box(
        title = "P-value",
        value = textOutput("p_value"),
        showcase = bsicons::bs_icon("graph-up"),
        theme = "info"
      )
    )
  ),
  card(
    full_screen = TRUE,
    card_header("Maximally Selected Rank Statistics Plot"),
    plotOutput("main_plot", height = "500px")
  )
)

server <- function(input, output, session) {
  
  mstat_result <- reactive({
    req(input$marker, input$pmethod)
    
    # DLBCL dataset from maxstat / survival packages
    data("DLBCL", package = "maxstat")
    
    # Construct formula dynamically based on selected marker
    fml <- as.formula(paste("Surv(time, cens) ~", input$marker))
    
    # Fit maxstat test using specified pmethod and LogRank method
    tryCatch({
      maxstat::maxstat.test(
        fml, 
        data = DLBCL, 
        smethod = "LogRank", 
        pmethod = input$pmethod
      )
    }, error = function(e) {
      showNotification(paste("Error fitting maxstat model:", e$message), type = "error")
      NULL
    })
  })
  
  output$cutpoint <- renderText({
    res <- mstat_result()
    req(res)
    est <- res$estimate
    if (is.null(est) || length(est) == 0) return("N/A")
    format(round(as.numeric(est), 4), nsmall = 4)
  })
  
  output$p_value <- renderText({
    res <- mstat_result()
    req(res)
    pval <- res$p.value
    if (is.null(pval) || length(pval) == 0) return("N/A")
    format(round(as.numeric(pval), 4), nsmall = 4)
  })
  
  output$main_plot <- renderPlot({
    res <- mstat_result()
    req(res)
    plot(res)
  }, res = 96)
}

shinyApp(ui = ui, server = server)