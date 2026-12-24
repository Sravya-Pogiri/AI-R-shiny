library(shiny)
library(survival)
library(bslib)

ui <- page_sidebar(
  title = "Cox Regression and Group Comparison",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Analysis Parameters",
    selectInput("covariate", "Covariate", choices = c("Age" = "age", "ECOG Performance" = "ph.ecog", "Weight Loss" = "wt.loss"), selected = "age"),
    selectInput("ties", "Ties Method", choices = c("efron", "breslow"), selected = "efron"),
    numericInput("rho", "Survdiff Rho", value = 0, step = 1),
    helpText("Results update automatically upon changing inputs.")
  ),
  layout_columns(
    col_widths = c(6, 6),
    card(
      card_header("Cox Model Hazard Ratio"),
      card_body(
        div(style = "font-size: 2rem; font-weight: bold; text-align: center; padding: 20px;",
            textOutput("hazard_ratio"))
      )
    ),
    card(
      card_header("Survdiff Chi-Square"),
      card_body(
        div(style = "font-size: 2rem; font-weight: bold; text-align: center; padding: 20px;",
            textOutput("chisq"))
      )
    )
  )
)

server <- function(input, output, session) {
  
  cox_fit <- reactive({
    req(input$covariate, input$ties)
    data(lung, package = "survival")
    
    # Build formula safely using reformulate
    form <- reformulate(input$covariate, response = "Surv(time, status)")
    
    fit <- survival::coxph(form, data = lung, ties = input$ties)
    fit
  })
  
  surv_diff_fit <- reactive({
    req(is.numeric(input$rho))
    data(lung, package = "survival")
    
    survival::survdiff(Surv(time, status) ~ sex, data = lung, rho = input$rho)
  })
  
  output$hazard_ratio <- renderText({
    fit <- cox_fit()
    coefs <- stats::coef(fit)
    if (length(coefs) > 0) {
      hr <- exp(coefs[1])
      format(round(hr, 4), nsmall = 4)
    } else {
      "NA"
    }
  })
  
  output$chisq <- renderText({
    sd_res <- surv_diff_fit()
    chi <- sd_res$chisq
    format(round(chi, 4), nsmall = 4)
  })
  
}

shinyApp(ui = ui, server = server)