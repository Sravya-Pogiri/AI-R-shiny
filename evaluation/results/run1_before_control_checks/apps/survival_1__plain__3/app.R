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
      plotOutput("main_plot"),
      layout_columns(
        card(
          card_header("Median Survival Time"),
          textOutput("median_surv")
        ),
        card(
          card_header("Survival Probability at Chosen Day"),
          textOutput("surv_prob")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  filtered_data <- reactive({
    req(input$max_age)
    subset(lung, age <= input$max_age)
  })
  
  surv_fit_obj <- reactive({
    dat <- filtered_data()
    if(nrow(dat) == 0) return(NULL)
    survfit(Surv(time, status) ~ 1, data = dat)
  })
  
  output$main_plot <- renderPlot({
    fit <- surv_fit_obj()
    req(fit)
    plot(fit, xlab = "Time (days)", ylab = "Survival Probability",
         main = "Overall Kaplan-Meier Curve")
    abline(v = input$day, col = "red", lty = 2)
  })
  
  output$median_surv <- renderText({
    fit <- surv_fit_obj()
    req(fit)
    sum_fit <- summary(fit)
    # Extract median survival time
    med <- stats::quantile(fit, probs = 0.5)$quantile
    if(is.null(med) || is.na(med)) {
      # Fallback if quantile accessor behaves differently
      med_val <- median(rep(fit$time, fit$n.event)) # rough fallback, but survfit summary is better
      # Actually, summary(fit)$table contains median
      med <- summary(fit)$table["median"]
    }
    if(is.na(med)) med <- NA
    round(as.numeric(med), 4)
  })
  
  output$surv_prob <- renderText({
    fit <- surv_fit_obj()
    req(fit)
    target_day <- input$day
    
    # summary with times
    sum_fit <- summary(fit, times = target_day, extend = TRUE)
    prob <- sum_fit$surv
    
    if(length(prob) == 0 || is.na(prob)) {
      # If exact time not found, find last available time <= target_day
      idx <- max(which(fit$time <= target_day))
      if(is.finite(idx) && idx > 0) {
        prob <- fit$surv[idx]
      } else {
        prob <- 1.0 # start at 1
      }
    }
    round(as.numeric(prob[1]), 4)
  })
}

shinyApp(ui = ui, server = server)