library(shiny)
library(bslib)
library(survival)

ui <- page_sidebar(
  title = "Kaplan-Meier Explorer",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Controls",
    numericInput("max_age", "Maximum Age:", value = 70, min = 1, max = 120),
    numericInput("day", "Day for Survival Probability:", value = 365, min = 0, max = 2000),
    hr(),
    h5("Median Survival Time"),
    textOutput("median_surv"),
    h5("Survival Probability at Chosen Day"),
    textOutput("surv_prob")
  ),
  card(
    card_header("Kaplan-Meier Survival Curve"),
    plotOutput("main_plot", height = "500px")
  )
)

server <- function(input, output, session) {
  
  filtered_data <- reactive({
    req(input$max_age)
    df <- lung
    # lung dataset columns: time, status (1=censored, 2=dead), age, etc.
    # Convert status to 0=censored, 1=dead for standard survival analysis
    df$status_bin <- df$status - 1
    subset(df, age <= input$max_age)
  })
  
  km_fit <- reactive({
    df <- filtered_data()
    validate(
      need(nrow(df) > 0, "No patients match the selected age filter.")
    )
    survival::survfit(Surv(time, status_bin) ~ 1, data = df)
  })
  
  output$main_plot <- renderPlot({
    fit <- km_fit()
    plot(fit, mark.time = TRUE, 
         xlab = "Time (Days)", 
         ylab = "Survival Probability", 
         main = "Kaplan-Meier Curve (Lung Data)",
         col = "#0054AD", lwd = 2)
    grid()
  })
  
  output$median_surv <- renderText({
    fit <- km_fit()
    sum_fit <- summary(fit)
    # Extract median survival time
    # survfit summary table or print often contains median
    med <- stats::quantile(fit, probs = 0.5)$quantile
    if (is.null(med) || is.na(med)) {
      # Fallback lookup if quantile method isn't direct
      surv_table <- data.frame(time = sum_fit$time, surv = sum_fit$surv)
      below <- surv_table[surv_table$surv <= 0.5, ]
      med <- if (nrow(below) > 0) min(below$time) else NA
    }
    
    if (is.na(med)) {
      "NA"
    } else {
      sprintf("%.4f", as.numeric(med))
    }
  })
  
  output$surv_prob <- renderText({
    fit <- km_fit()
    req(input$day)
    
    sum_fit <- summary(fit, times = input$day, extend = TRUE)
    # sum_fit$surv gives survival at requested times
    surv_val <- if (length(sum_fit$surv) > 0) sum_fit$surv[1] else NA
    
    if (is.na(surv_val)) {
      "NA"
    } else {
      sprintf("%.4f", as.numeric(surv_val))
    }
  })
}

shinyApp(ui, server)