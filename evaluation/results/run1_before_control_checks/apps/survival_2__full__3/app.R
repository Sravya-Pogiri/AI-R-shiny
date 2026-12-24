library(survival)
library(bslib)

ui <- page_sidebar(
  title = "Cox regression and group comparison",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Model Inputs",
    selectInput("covariate", "Covariate", choices = c("age", "ph.ecog", "wt.loss"), selected = "age"),
    selectInput("ties", "Ties Method", choices = c("efron", "breslow"), selected = "efron"),
    numericInput("rho", "Rho (Survdiff)", value = 0)
  ),
  layout_columns(
    col_widths = c(6, 6),
    card(
      card_header("Cox Proportional Hazards: Hazard Ratio"),
      card_body(
        textOutput("hazard_ratio")
      )
    ),
    card(
      card_header("Group Comparison (survdiff by Sex): Chi-Square"),
      card_body(
        textOutput("chisq")
      )
    )
  )
)

server <- function(input, output, session) {
  
  cox_fit <- reactive({
    req(input$covariate, input$ties)
    df <- lung
    df$status <- df$status - 1
    f <- as.formula(paste0("Surv(time, status) ~ ", input$covariate))
    survival::coxph(f, data = df, ties = input$ties)
  })
  
  diff_fit <- reactive({
    req(!is.null(input$rho))
    df <- lung
    df$status <- df$status - 1
    survival::survdiff(Surv(time, status) ~ sex, data = df, rho = input$rho)
  })
  
  output$hazard_ratio <- renderText({
    fit <- cox_fit()
    coefs <- stats::coef(fit)
    if (length(coefs) > 0 && !is.na(coefs[1])) {
      hr <- exp(coefs[1])
      round(hr, 4)
    } else {
      NA_real_
    }
  })
  
  output$chisq <- renderText({
    res <- diff_fit()
    round(res$chisq, 4)
  })
}

shinyApp(ui, server)