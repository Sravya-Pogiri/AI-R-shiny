library(shiny)
library(bslib)
library(survival)

ui <- page_sidebar(
  title = "Cox Regression and Group Comparison (lung data)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Model Parameters",
    selectInput("covariate", "Covariate", choices = c("age", "ph.ecog", "wt.loss"), selected = "age"),
    selectInput("ties", "Ties Method", choices = c("efron", "breslow"), selected = "efron"),
    numericInput("rho", "Survdiff rho", value = 0)
  ),
  layout_columns(
    col_widths = c(6, 6),
    card(
      card_header("Cox Regression Hazard Ratio"),
      card_body(
        textOutput("hazard_ratio")
      )
    ),
    card(
      card_header("Survdiff Chi-Square"),
      card_body(
        textOutput("chisq")
      )
    )
  )
)

server <- function(input, output, session) {
  
  cox_result <- reactive({
    req(input$covariate, input$ties)
    df <- survival::lung
    df$status <- df$status - 1 # convert status 1,2 to 0,1 for right censoring if needed, or leave as in lung dataset where status is 1=censored, 2=dead. Wait, survival lung dataset has status: 1=censored, 2=dead, so status - 1 gives 0=censored, 1=dead.
    
    # Let's ensure proper subsetting and formula creation
    df_sub <- df[!is.na(df[[input$covariate]]) & !is.na(df$time) & !is.na(df$status), ]
    
    f <- as.formula(paste0("Surv(time, status) ~ ", input$covariate))
    
    fit <- survival::coxph(f, data = df_sub, ties = input$ties)
    # Extract hazard ratio directly from coefficients: exp(coef)
    coefs <- fit$coefficients
    if (length(coefs) > 0 && !is.na(coefs[1])) {
      exp(coefs[1])
    } else {
      NA_real_
    }
  })
  
  survdiff_result <- reactive({
    req(!is.null(input$rho))
    df <- survival::lung
    df_sub <- df[!is.na(df$sex) & !is.na(df$time) & !is.na(df$status), ]
    
    sd_fit <- survival::survdiff(Surv(time, status) ~ sex, data = df_sub, rho = input$rho)
    sd_fit$chisq
  })
  
  output$hazard_ratio <- renderText({
    hr <- cox_result()
    req(!is.na(hr))
    round(hr, 4)
  })
  
  output$chisq <- renderText({
    chi <- survdiff_result()
    req(!is.na(chi))
    round(chi, 4)
  })
}

shinyApp(ui = ui, server = server)