library(shiny)
library(bslib)
library(survival)

ui <- page_sidebar(
  title = "Kaplan-Meier Explorer",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Controls",
    numericInput("max_age", "Maximum Age", value = 70, min = 0, max = 120, step = 1),
    numericInput("day", "Evaluation Day", value = 365, min = 0, max = 2000, step = 1),
    helpText("Filter the built-in lung dataset by age and evaluate survival metrics.")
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
    df <- df[!is.na(df$age) & !is.na(df$time) & !is.na(df$status), ]
    df[df$age <= input$max_age, ]
  })
  
  km_fit <- reactive({
    data <- filtered_data()
    validate(
      need(nrow(data) > 0, "No data available for the selected maximum age criteria.")
    )
    survival::survfit(Surv(time, status) ~ 1, data = data)
  })
  
  output$main_plot <- renderPlot({
    fit <- km_fit()
    plot(fit, 
         xlab = "Time (Days)", 
         ylab = "Survival Probability", 
         main = "Kaplan-Meier Survival Curve (Lung Dataset)",
         col = "#0054AD", 
         lwd = 2,
         mark.time = TRUE)
    grid()
  })
  
  output$median_surv <- renderText({
    fit <- km_fit()
    surv_times <- fit$time
    surv_probs <- fit$surv
    
    med_idx <- which(surv_probs <= 0.5)
    if (length(med_idx) > 0) {
      med_val <- surv_times[min(med_idx)]
      sprintf("%.4f", med_val)
    } else {
      max_t <- max(surv_times, na.rm = TRUE)
      if (is.finite(max_t)) {
        sprintf("%.4f", max_t)
      } else {
        "0.0000"
      }
    }
  })
  
  output$surv_prob <- renderText({
    req(input$day)
    fit <- km_fit()
    surv_times <- fit$time
    surv_probs <- fit$surv
    
    if (length(surv_times) > 0) {
      idx <- which(surv_times <= input$day)
      if (length(idx) > 0) {
        prob <- surv_probs[max(idx)]
        sprintf("%.4f", prob)
      } else {
        sprintf("%.4f", surv_probs[1])
      }
    } else {
      "0.0000"
    }
  })
}

shinyApp(ui, server)