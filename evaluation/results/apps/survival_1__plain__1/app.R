library(shiny)
library(bslib)
library(survival)

# Prepare data
data(lung, package = "survival")

ui <- page_sidebar(
  title = "Kaplan-Meier Explorer",
  sidebar = sidebar(
    numericInput("max_age", "Max Age", value = 70),
    numericInput("day", "Day", value = 365)
  ),
  navset_card_tab(
    nav_panel(
      title = "Kaplan-Meier explorer",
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
        card_header("Survival Curve"),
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
    survfit(Surv(time, status) ~ 1, data = dat)
  })
  
  output$median_surv <- renderText({
    fit <- fit_model()
    sum_fit <- summary(fit)
    # Extract median survival
    med <- median(fit)
    if (is.na(med)) {
      # Fallback if median is not reached
      med_val <- NA
    } else {
      med_val <- med
    }
    round(as.numeric(med_val), 4)
  })
  
  output$surv_prob <- renderText({
    req(input$day)
    fit <- fit_model()
    sum_fit <- summary(fit, times = input$day, extend = TRUE)
    prob <- sum_fit$surv[1]
    if (length(prob) == 0 || is.na(prob)) {
      # If day is beyond max time, summary(..., extend=TRUE) handles it,
      # but just in case:
      prob <- 0
    }
    round(prob, 4)
  })
  
  output$main_plot <- renderPlot({
    fit <- fit_model()
    plot(fit, xlab = "Time (Days)", ylab = "Survival Probability", 
         main = "Overall Kaplan-Meier Curve", col = "blue", lwd = 2)
    abline(v = input$day, col = "red", lty = 2)
  })
  
}

shinyApp(ui = ui, server = server)