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
    card_header("Log-rank Group Comparison (by Sex)"),
    card_body(
      p("Chi-square statistic:"),
      textOutput("chisq")
    )
  )
)

server <- function(input, output, session) {
  
  cox_res <- reactive({
    data(lung, package = "survival")
    formula_str <- paste0("Surv(time, status) ~ ", input$covariate)
    fit <- coxph(as.formula(formula_str), data = lung, ties = input$ties)
    summary(fit)
  })
  
  diff_res <- reactive({
    data(lung, package = "survival")
    survdiff(Surv(time, status) ~ sex, data = lung, rho = input$rho)
  })
  
  output$hazard_ratio <- renderText({
    res <- cox_res()
    hr <- exp(res$coefficients[1])
    round(hr, 4)
  })
  
  output$chisq <- renderText({
    res <- diff_res()
    chi <- res$chisq
    round(chi, 4)
  })
  
}

shinyApp(ui = ui, server = server)