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
  card(
    card_header("Cox Proportional Hazards Model"),
    card_body(
      p("Hazard Ratio for selected covariate:"),
      textOutput("hazard_ratio")
    )
  ),
  card(
    card_header("Group Comparison (Sex)"),
    card_body(
      p("Log-rank test Chi-Square statistic:"),
      textOutput("chisq")
    )
  )
)

server <- function(input, output, session) {
  
  cox_model <- reactive({
    data <- survival::lung
    data$status <- data$status - 1 # 0=censored, 1=dead
    formula_str <- sprintf("Surv(time, status) ~ %s", input$covariate)
    coxph(as.formula(formula_str), data = data, ties = input$ties)
  })
  
  diff_model <- reactive({
    data <- survival::lung
    survdiff(Surv(time, status) ~ sex, data = data, rho = input$rho)
  })
  
  output$hazard_ratio <- renderText({
    model <- cox_model()
    hr <- exp(coef(model)[input$covariate])
    round(hr, 4)
  })
  
  output$chisq <- renderText({
    sd <- diff_model()
    round(sd$chisq, 4)
  })
}

shinyApp(ui = ui, server = server)