library(shiny)
library(bslib)
library(survival)

ui <- page_sidebar(
  title = "Cox regression and group comparison",
  sidebar = sidebar(
    selectInput("covariate", "Covariate:", choices = c("age", "ph.ecog", "wt.loss"), selected = "age"),
    selectInput("ties", "Ties method:", choices = c("efron", "breslow"), selected = "efron"),
    numericInput("rho", "Rho for survdiff:", value = 0)
  ),
  card(
    card_header("Cox Model Hazard Ratio"),
    textOutput("hazard_ratio")
  ),
  card(
    card_header("Log-rank Test Chi-Square"),
    textOutput("chisq")
  )
)

server <- function(input, output, session) {
  
  cox_model <- reactive({
    data <- lung
    formula_str <- paste("Surv(time, status) ~", input$covariate)
    coxph(as.formula(formula_str), data = data, ties = input$ties)
  })
  
  surv_diff <- reactive({
    survdiff(Surv(time, status) ~ sex, data = lung, rho = input$rho)
  })
  
  output$hazard_ratio <- renderText({
    fit <- cox_model()
    hr <- exp(coef(fit)[1])
    round(hr, 4)
  })
  
  output$chisq <- renderText({
    sd <- surv_diff()
    chisq_val <- sd$chisq
    round(chisq_val, 4)
  })
}

shinyApp(ui = ui, server = server)