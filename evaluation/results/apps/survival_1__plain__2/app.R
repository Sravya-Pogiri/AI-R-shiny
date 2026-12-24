library(shiny)
library(bslib)
library(survival)

data(lung)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "bootstrap"),
  title = "Kaplan-Meier Explorer",
  
  layout_sidebar(
    sidebar = sidebar(
      title = "Parameters",
      numericInput("max_age", "Max Age:", value = 70),
      numericInput("day", "Day for Survival Probability:", value = 365)
    ),
    
    navset_card_tab(
      nav_panel(
        title = "Kaplan-Meier explorer",
        layout_columns(
          col_widths = c(6, 6),
          card(
            card_header("Median Survival Time"),
            card_body(
              h3(textOutput("median_surv"))
            )
          ),
          card(
            card_header("Survival Probability at Chosen Day"),
            card_body(
              h3(textOutput("surv_prob"))
            )
          )
        ),
        card(
          card_header("Overall Kaplan-Meier Curve"),
          card_body(
            plotOutput("main_plot")
          )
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
  
  fit_model <- reactive({
    dat <- filtered_data()
    survfit(Surv(time, status) ~ 1, data = dat)
  })
  
  output$median_surv <- renderText({
    fit <- fit_model()
    sum_fit <- summary(fit)
    med <- median(fit)
    
    if (is.na(med)) {
      # Fallback if median is not reached
      surv_table <- summary(fit, times = fit$time)
      idx <- which(surv_table$surv <= 0.5)
      val <- if(length(idx) > 0) surv_table$time[idx[1]] else NA
      if(is.na(val)) return("NA")
      return(round(val, 4))
    }
    
    round(med, 4)
  })
  
  output$surv_prob <- renderText({
    req(input$day)
    fit <- fit_model()
    
    # summary with times handles exact or closest previous time point
    sum_fit <- summary(fit, times = input$day, extend = TRUE)
    prob <- sum_fit$surv[1]
    
    if (length(prob) == 0 || is.na(prob)) {
      # If extend=TRUE doesn't cover, find last known or 0/1
      times <- fit$time
      survs <- fit$surv
      if (input$day < min(times)) {
        prob <- 1
      } else if (input$day > max(times)) {
        prob <- tail(survs, 1)
      } else {
        prob <- NA
      }
    }
    
    round(prob, 4)
  })
  
  output$main_plot <- renderPlot({
    fit <- fit_model()
    plot(fit, xlab = "Time (Days)", ylab = "Survival Probability", 
         main = "Overall Kaplan-Meier Curve", col = "#0d6efd", lwd = 2)
    abline(v = input$day, lty = 2, col = "red")
  })
}

shinyApp(ui = ui, server = server)