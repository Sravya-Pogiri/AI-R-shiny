library(shiny)
library(bslib)
library(survival)

# Prepare lung data
data(lung, package = "survival")

ui <- page_sidebar(
  title = "Kaplan-Meier explorer",
  sidebar = sidebar(
    numericInput("max_age", "Max Age", value = 70),
    numericInput("day", "Day", value = 365)
  ),
  navset_card_tab(
    nav_panel(
      "Kaplan-Meier explorer",
      layout_columns(
        col_widths = c(6, 6),
        card(
          card_header("Median Survival Time"),
          textOutput("median_surv")
        ),
        card(
          card_header("Survival Probability at Day"),
          textOutput("surv_prob")
        )
      ),
      card(
        card_header("Kaplan-Meier Curve"),
        plotOutput("main_plot")
      )
    )
  )
)

server <- function(input, output, session) {
  
  filtered_data <- reactive({
    req(input$max_age)
    subset(lung, age <= input$max_age)
  })
  
  fit_model <- reactive({
    df <- filtered_data()
    req(nrow(df) > 0)
    survfit(Surv(time, status) ~ 1, data = df)
  })
  
  output$median_surv <- renderText({
    fit <- fit_model()
    sum_fit <- summary(fit)
    med <- median(fit)
    
    val <- if (!is.na(med)) {
      med
    } else {
      # Fallback if median is not reached within max follow-up
      max_time <- max(fit$time, na.rm = TRUE)
      if (any(fit$surv <= 0.5)) {
        min(fit$time[fit$surv <= 0.5])
      } else {
        NA_real_
      }
    }
    
    if (is.na(val)) {
      "NA"
    } else {
      round(as.numeric(val), 4)
    }
  })
  
  output$surv_prob <- renderText({
    fit <- fit_model()
    req(input$day)
    
    # summary with times
    sum_fit <- summary(fit, times = input$day, extend = TRUE)
    
    if (length(sum_fit$surv) > 0) {
      prob <- sum_fit$surv[1]
    } else {
      # find last known survival before or at the day
      idx <- which(fit$time <= input$day)
      if (length(idx) > 0) {
        prob <- fit$surv[max(idx)]
      } else {
        prob <- 1.0 # Before first event
      }
    }
    
    round(as.numeric(prob), 4)
  })
  
  output$main_plot <- renderPlot({
    fit <- fit_model()
    req(input$day)
    
    plot(fit, 
         xlab = "Time (days)", 
         ylab = "Survival Probability", 
         main = "Overall Kaplan-Meier Curve",
         mark.time = TRUE)
    
    # Add vertical line for chosen day
    abline(v = input$day, col = "red", lty = 2)
  })
}

shinyApp(ui = ui, server = server)