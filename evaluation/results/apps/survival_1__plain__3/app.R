library(shiny)
library(bslib)
library(survival)

# Prepare lung data
data(lung, package = "survival")

ui <- page_sidebar(
  title = "Kaplan-Meier explorer",
  sidebar = sidebar(
    numericInput("max_age", "max_age", value = 70),
    numericInput("day", "day", value = 365)
  ),
  card(
    card_header("Kaplan-Meier Curve"),
    plotOutput("main_plot")
  ),
  layout_column_wrap(
    width = 1/2,
    card(
      card_header("Median Survival Time"),
      textOutput("median_surv")
    ),
    card(
      card_header("Survival Probability at Day"),
      textOutput("surv_prob")
    )
  )
)

server <- function(input, output, session) {
  
  filtered_data <- reactive({
    req(input$max_age)
    subset(lung, age <= input$max_age)
  })
  
  fit_surv <- reactive({
    dat <- filtered_data()
    survfit(Surv(time, status) ~ 1, data = dat)
  })
  
  output$main_plot <- renderPlot({
    fit <- fit_surv()
    plot(fit, xlab = "Time", ylab = "Survival Probability", 
         main = "Overall Kaplan-Meier Curve")
    if (!is.null(input$day)) {
      abline(v = input$day, col = "red", lty = 2)
    }
  })
  
  output$median_surv <- renderText({
    fit <- fit_surv()
    sum_fit <- summary(fit)
    # Extract median survival
    med <- median(fit)
    if (is.na(med)) {
      # Fallback if median is not reached
      surv_table <- summary(fit, times = fit$time)
      idx <- which(surv_table$surv <= 0.5)
      if (length(idx) > 0) {
        med <- surv_table$time[idx[1]]
      } else {
        med <- NA
      }
    }
    if (is.na(med)) {
      "NA"
    } else {
      round(as.numeric(med), 4)
    }
  })
  
  output$surv_prob <- renderText({
    req(input$day)
    fit <- fit_surv()
    # summary with times
    s <- summary(fit, times = input$day, extend = TRUE)
    prob <- s$surv
    if (length(prob) == 0) {
      prob <- 1.0
    } else {
      prob <- prob[1]
    }
    round(prob, 4)
  })
}

shinyApp(ui = ui, server = server)