library(shiny)
library(bslib)
library(survival)

ui <- page_sidebar(
  title = "Cox regression and group comparison",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Model Parameters",
    selectInput("covariate", "Covariate", choices = c("age", "ph.ecog", "wt.loss"), selected = "age"),
    selectInput("ties", "Ties Method", choices = c("efron", "breslow"), selected = "efron"),
    numericInput("rho", "Rho (survdiff)", value = 0)
  ),
  layout_columns(
    col_widths = c(6, 6),
    card(
      card_header("Cox Regression Hazard Ratio"),
      card_body(
        div(style = "font-size: 24px; font-weight: bold; text-align: center; padding: 20px;",
            textOutput("hazard_ratio"))
      )
    ),
    card(
      card_header("Survdiff Chi-Square Statistic"),
      card_body(
        div(style = "font-size: 24px; font-weight: bold; text-align: center; padding: 20px;",
            textOutput("chisq"))
      )
    )
  )
)

server <- function(input, output, session) {
  
  cox_fit <- reactive({
    req(input$covariate, input$ties)
    lung_clean <- lung[!is.na(lung[[input$covariate]]) & !is.na(lung$time) & !is.na(lung$status), ]
    validate(need(nrow(lung_clean) > 0, "No data available for selected covariate."))
    
    formula_str <- paste0("Surv(time, status) ~ ", input$covariate)
    form <- as.formula(formula_str)
    
    survival::coxph(form, data = lung_clean, ties = input$ties)
  })
  
  surv_diff <- reactive({
    req(is.numeric(input$rho))
    survival::survdiff(Surv(time, status) ~ sex, data = lung, rho = input$rho)
  })
  
  output$hazard_ratio <- renderText({
    fit <- cox_fit()
    coefs <- stats::coef(fit)
    validate(need(length(coefs) > 0, "Could not extract coefficients."))
    hr <- exp(coefs[1])
    round(as.numeric(hr), 4)
  })
  
  output$chisq <- renderText({
    sd_res <- surv_diff()
    round(as.numeric(sd_res$chisq), 4)
  })
}

shinyApp(ui = ui, server = server)