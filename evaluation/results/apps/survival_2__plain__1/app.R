library(shiny)
library(bslib)
library(survival)

ui <- page_sidebar(
  title = "Cox regression and group comparison",
  sidebar = sidebar(
    selectInput("covariate", "Covariate", choices = c("age", "ph.ecog", "wt.loss"), selected = "age"),
    selectInput("ties", "Ties method", choices = c("efron", "breslow"), selected = "efron"),
    numericInput("rho", "Rho (survdiff)", value = 0)
  ),
  layout_column_wrap(
    width = 1/2,
    card(
      card_header("Hazard Ratio"),
      textOutput("hazard_ratio")
    ),
    card(
      card_header("Chi-square (Sex comparison)"),
      textOutput("chisq")
    )
  )
)

server <- function(input, output, session) {
  
  cox_model <- reactive({
    data <- lung
    # Handle missing values for the selected covariate
    data <- data[!is.na(data[[input$covariate]]) & !is.na(data$time) & !is.na(data$status), ]
    
    formula_str <- paste0("Surv(time, status) ~ ", input$covariate)
    coxph(as.formula(formula_str), data = data, ties = input$ties)
  })
  
  diff_model <- reactive({
    survdiff(Surv(time, status) ~ sex, data = lung, rho = input$rho)
  })
  
  output$hazard_ratio <- renderText({
    fit <- cox_model()
    hr <- exp(coef(fit)[1])
    round(as.numeric(hr), 4)
  })
  
  output$chisq <- renderText({
    fit <- diff_model()
    chisq_val <- fit$chisq
    round(as.numeric(chisq_val), 4)
  })
}

shinyApp(ui, server)