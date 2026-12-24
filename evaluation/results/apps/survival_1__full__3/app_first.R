library(shiny)
library(bslib)
library(survival)

ui <- page_sidebar(
  title = "Kaplan-Meier Explorer",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Controls",
    numericInput("max_age", "Maximum Age:", value = 70, min = 0, max = 120, step = 1),
    numericInput("day", "Evaluation Day:", value = 365, min = 0, max = 3650, step = 1),
    helpText("The app uses the built-in lung dataset, filtering patients by the maximum age specified above.")
  ),
  layout_columns(
    col_widths = 12,
    card(
      card_header("Kaplan-Meier Survival Curve"),
      plotOutput("main_plot", height = "450px")
    )
  ),
  layout_columns(
    col_widths = c(6, 6),
    value_box(
      title = "Median Survival Time",
      value = textOutput("median_surv"),
      theme = "primary"
    ),
    value_box(
      title = "Survival Probability at Day",
      value = textOutput("surv_prob"),
      theme = "info"
    )
  )
)

server <- function(input, output, session) {
  
  filtered_data <- reactive({
    req(input$max_age)
    df <- survival::lung
    df <- df[!is.na(df$age) & df$age <= input$max_age, ]
    df
  })
  
  fit_model <- reactive({
    data <- filtered_data()
    validate(
      need(nrow(data) > 0, "No patients left after filtering by maximum age. Please increase the max age.")
    )
    # survival::survfit call
    survival::survfit(Surv(time, status) ~ 1, data = data)
  })
  
  output$main_plot <- renderPlot({
    fit <- fit_model()
    plot(fit, 
         main = "Kaplan-Meier Survival Curve (Lung Data)", 
         xlab = "Time (Days)", 
         ylab = "Survival Probability",
         col = "#2c3e50", lwd = 2,
         mark.time = TRUE)
    
    # Highlight the evaluation day if within range
    req(input$day)
    abline(v = input$day, col = "red", lty = 2, lwd = 1.5)
  }, res = 96)
  
  output$median_surv <- renderText({
    fit <- fit_model()
    sum_fit <- summary(fit)
    # Extract median survival time
    med <- fit$median
    if (is.null(med) || length(med) == 0 || is.na(med[1])) {
      return("NA")
    }
    formatC(round(med[1], 4), format = "f", digits = 4)
  })
  
  output$surv_prob <- renderText({
    fit <- fit_model()
    req(input$day)
    
    # Extract survival probabilities and times
    times <- fit$time
    surv_probs <- fit$surv
    
    if (is.null(times) || length(times) == 0) {
      return("NA")
    }
    
    # Find the last time point <= input$day
    idx <- which(times <= input$day)
    if (length(idx) == 0) {
      # If day is smaller than the first event time, survival is 1.0
      prob <- 1.0
    } else {
      prob <- surv_probs[max(idx)]
    }
    
    formatC(round(prob, 4), format = "f", digits = 4)
  })
}

shinyApp(ui = ui, server = server)