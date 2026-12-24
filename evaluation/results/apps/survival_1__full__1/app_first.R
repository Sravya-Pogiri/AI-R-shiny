library(shiny)
library(bslib)
library(survival)

ui <- page_sidebar(
  title = "Kaplan-Meier Explorer",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Controls",
    numericInput("max_age", "Max Age", value = 70, min = 1, max = 120, step = 1),
    numericInput("day", "Evaluation Day", value = 365, min = 1, max = 2000, step = 1)
  ),
  layout_columns(
    col_widths = c(8, 4),
    card(
      card_header("Kaplan-Meier Survival Curve"),
      plotOutput("main_plot", height = "450px")
    ),
    card(
      card_header("Summary Statistics"),
      div(
        tags$b("Median Survival Time:"),
        verbatimTextOutput("median_surv", placeholder = FALSE)
      ),
      div(
        tags$b("Survival Probability at Day:"),
        verbatimTextOutput("surv_prob", placeholder = FALSE)
      )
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
  
  fit_model <- reactive({
    data <- filtered_data()
    validate(
      need(nrow(data) > 0, "No data available for the selected age limit.")
    )
    survival::survfit(Surv(time, status) ~ 1, data = data)
  })
  
  output$main_plot <- renderPlot({
    fit <- fit_model()
    plot(fit, 
         xlab = "Time (Days)", 
         ylab = "Survival Probability", 
         main = "Kaplan-Meier Curve (Overall)",
         col = "#2c3e50", lwd = 2,
         mark.time = TRUE)
  })
  
  output$median_surv <- renderText({
    fit <- fit_model()
    sum_fit <- summary(fit)
    med <- stats::quantile(fit, probs = 0.5)$quantile
    if (is.null(med) || is.na(med)) {
      # Fallback calculation if summary table has it
      # survival::survfit summary table or quantile
      res <- tryCatch({
        # find time where surv <= 0.5
        idx <- which(fit$surv <= 0.5)
        if (length(idx) > 0) fit$time[min(idx)] else NA
      }, error = function(e) NA)
      med <- res
    }
    if (length(med) == 0 || is.na(med)) {
      "NA"
    } else {
      sprintf("%.4f", as.numeric(med[1]))
    }
  })
  
  output$surv_prob <- renderText({
    req(input$day)
    fit <- fit_model()
    # Find survival probability at or closest to input$day
    times <- fit$time
    surv <- fit$surv
    
    if (length(times) == 0) return("NA")
    
    # If chosen day is less than the first event time, surv is 1.0
    if (input$day < times[1]) {
      prob <- 1.0
    } else {
      # Find the last time index <= input$day
      idx <- max(which(times <= input$day))
      if (is.infinite(idx) || idx < 1) {
        prob <- 1.0
      } else {
        prob <- surv[idx]
      }
    }
    sprintf("%.4f", as.numeric(prob))
  })
}

shinyApp(ui = ui, server = server)