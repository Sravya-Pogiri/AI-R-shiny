library(shiny)
library(bslib)
library(survival)

ui <- page_sidebar(
  title = "Kaplan-Meier Explorer",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Patient Filters",
    numericInput("max_age", "Maximum Age:", value = 70, min = 1, max = 120, step = 1),
    numericInput("day", "Day for Probability Estimate:", value = 365, min = 0, max = 2000, step = 1),
    helpText("The Kaplan-Meier curve, median survival, and survival probability update automatically.")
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
      card_header("Survival Probability at Selected Day"),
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
    df <- lung
    df <- df[!is.na(df$age) & !is.na(df$time) & !is.na(df$status), ]
    subset(df, age <= input$max_age)
  })
  
  fitted_model <- reactive({
    data <- filtered_data()
    validate(
      need(nrow(data) > 0, "No patients match the selected maximum age criteria.")
    )
    survival::survfit(Surv(time, status) ~ 1, data = data)
  })
  
  output$main_plot <- renderPlot({
    km_fit <- fitted_model()
    plot(km_fit, 
         xlab = "Time (Days)", 
         ylab = "Survival Probability", 
         main = "Overall Kaplan-Meier Survival Curve",
         col = "#0054AD", 
         lwd = 2,
         mark.time = TRUE)
    grid(col = "lightgray", lty = "dotted")
  }, res = 96)
  
  output$median_surv <- renderText({
    km_fit <- fitted_model()
    summary_fit <- summary(km_fit)
    med <- summary_fit$table["median"]
    if (is.null(med) || is.na(med)) {
      return("NA")
    }
    formatC(round(as.numeric(med), 4), format = "f", digits = 4)
  })
  
  output$surv_prob <- renderText({
    km_fit <- fitted_model()
    req(input$day)
    
    # Extract survival times and probabilities from survfit object
    times <- km_fit$time
    surv <- km_fit$surv
    
    if (is.null(times) || length(times) == 0) {
      return("NA")
    }
    
    target_day <- input$day
    
    # If target day is before the first recorded failure/censoring time, survival prob is 1
    if (target_day < times[1]) {
      prob <- 1.0
    } else {
      # Find the latest time step <= target_day
      idx <- max(which(times <= target_day))
      if (is.infinite(idx) || idx < 1) {
        prob <- 1.0
      } else {
        prob <- surv[idx]
      }
    }
    
    formatC(round(as.numeric(prob), 4), format = "f", digits = 4)
  })
}

shinyApp(ui = ui, server = server)