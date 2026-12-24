library(shiny)
library(survival)
library(bslib)

ui <- page_sidebar(
  title = "Kaplan-Meier Explorer",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Controls",
    numericInput("max_age", "Max Age", value = 70, min = 1, max = 120, step = 1),
    numericInput("day", "Day for Survival Prob", value = 365, min = 1, max = 2000, step = 1)
  ),
  layout_columns(
    col_widths = c(12),
    card(
      card_header("Kaplan-Meier Survival Curve"),
      plotOutput("main_plot", height = "450px")
    )
  ),
  layout_columns(
    col_widths = c(6, 6),
    card(
      card_header("Median Survival Time"),
      card_body(
        div(style = "font-size: 24px; font-weight: bold; text-align: center;",
            textOutput("median_surv"))
      )
    ),
    card(
      card_header("Survival Probability at Chosen Day"),
      card_body(
        div(style = "font-size: 24px; font-weight: bold; text-align: center;",
            textOutput("surv_prob"))
      )
    )
  )
)

server <- function(input, output, session) {
  
  filtered_data <- reactive({
    req(input$max_age)
    lung_df <- lung
    lung_df <- lung_df[!is.na(lung_df$age) & !is.na(lung_df$time) & !is.na(lung_df$status), ]
    lung_df[lung_df$age <= input$max_age, ]
  })
  
  fit_model <- reactive({
    data <- filtered_data()
    validate(
      need(nrow(data) > 0, "No patients match the selected age filter.")
    )
    survival::survfit(Surv(time, status) ~ 1, data = data)
  })
  
  output$main_plot <- renderPlot({
    fit <- fit_model()
    plot(fit, mark.time = TRUE, 
         xlab = "Time (Days)", 
         ylab = "Survival Probability", 
         main = "Overall Kaplan-Meier Survival Curve",
         col = "#0054AD", lwd = 2)
    grid()
  }, res = 96)
  
  output$median_surv <- renderText({
    fit <- fit_model()
    summ <- summary(fit)
    # Extract median survival time
    med <- stats::quantile(fit, probs = 0.5)$quantile
    if (is.null(med) || length(med) == 0 || is.na(med)) {
      # Fallback lookup from summary table if quantile fails
      surv_tbl <- data.frame(time = summ$time, surv = summ$surv)
      below_half <- surv_tbl[surv_tbl$surv <= 0.5, ]
      if (nrow(below_half) > 0) {
        med <- min(below_half$time)
      } else {
        med <- NA
      }
    }
    if (is.na(med)) {
      return("N/A")
    }
    round(as.numeric(med), 4)
  })
  
  output$surv_prob <- renderText({
    req(input$day)
    fit <- fit_model()
    summ <- summary(fit, times = input$day, extend = TRUE)
    # summ$surv gives survival probability at requested time(s)
    prob <- if (length(summ$surv) > 0) summ$surv[1] else NA
    if (is.na(prob)) {
      # If exact time not found, find the last survival time <= input$day
      times <- fit$time
      survs <- fit$surv
      valid_idx <- which(times <= input$day)
      if (length(valid_idx) > 0) {
        prob <- survs[max(valid_idx)]
      } else {
        prob <- 1.0 # Before first event
      }
    }
    round(as.numeric(prob), 4)
  })
  
}

shinyApp(ui, server)