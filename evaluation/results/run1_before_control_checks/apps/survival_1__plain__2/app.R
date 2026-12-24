library(shiny)
library(bslib)
library(survival)

# Prepare lung data
data(lung, package = "survival")

ui <- page_sidebar(
  title = "Kaplan-Meier Explorer",
  sidebar = sidebar(
    numericInput("max_age", "Max Age:", value = 70),
    numericInput("day", "Day for Survival Probability:", value = 365)
  ),
  navset_card_tab(
    nav_panel(
      title = "Kaplan-Meier explorer",
      layout_sidebar(
        sidebar = sidebar(
          title = "Summary Statistics",
          tags$div(
            tags$strong("Median Survival Time:"),
            textOutput("median_surv", inline = TRUE)
          ),
          tags$div(
            tags$strong("Survival Probability at Chosen Day:"),
            textOutput("surv_prob", inline = TRUE)
          )
        ),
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
    dat <- filtered_data()
    req(nrow(dat) > 0)
    survfit(Surv(time, status) ~ 1, data = dat)
  })
  
  output$main_plot <- renderPlot({
    fit <- fit_model()
    plot(fit, 
         xlab = "Time (Days)", 
         ylab = "Survival Probability", 
         main = "Overall Kaplan-Meier Curve",
         mark.time = TRUE)
  })
  
  output$median_surv <- renderText({
    fit <- fit_model()
    sum_fit <- summary(fit)
    med <- median(fit)
    
    val <- if (!is.na(med)) {
      med
    } else {
      # Fallback if median is beyond max follow-up
      max(fit$time[fit$surv >= 0.5], na.rm = TRUE)
    }
    
    if (is.infinite(val) || is.nan(val)) {
      # Extract from summary table if needed
      # survival::survmedian gives the standard calculation
      med_table <- print(fit, print.rmean = FALSE)
      # safer approach via summary or survmedian
      med_val <- quantile(fit, 0.5)$quantile
      val <- if(length(med_val) > 0) med_val[1] else NA
    }
    
    # Using standard survival median accessor
    med_res <- quantile(fit, probs = 0.5)$quantile
    res <- if(!is.null(med_res) && length(med_res) > 0 && !is.na(med_res)) med_res else NA
    
    if(is.na(res)) {
      # Try alternative extraction
      surv_df <- data.frame(time = fit$time, surv = fit$surv)
      below_half <- surv_df$time[surv_df$surv <= 0.5]
      res <- if(length(below_half) > 0) min(below_half) else max(fit$time)
    }
    
    round(res, 4)
  })
  
  output$surv_prob <- renderText({
    fit <- fit_model()
    req(input$day)
    
    # Find survival probability at or before the chosen day
    # summary(fit, times = input$day) gives the exact or interpolated surv
    s_sum <- summary(fit, times = input$day, extend = TRUE)
    
    prob <- if (length(s_sum$surv) > 0) {
      s_sum$surv[1]
    } else {
      1.0
    }
    
    round(prob, 4)
  })
}

shinyApp(ui = ui, server = server)