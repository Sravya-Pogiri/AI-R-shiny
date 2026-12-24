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
    numericInput("rho", "Survdiff Rho", value = 0)
  ),
  layout_columns(
    col_widths = c(6, 6),
    value_box(
      title = "Hazard Ratio (Exp(coef))",
      value = textOutput("hazard_ratio"),
      theme = "primary"
    ),
    value_box(
      title = "Survdiff Chi-Square",
      value = textOutput("chisq"),
      theme = "info"
    )
  )
)

server <- function(input, output, session) {
  
  lung_data <- reactive({
    data(lung)
    lung
  })
  
  cox_fit <- reactive({
    req(input$covariate, input$ties, lung_data())
    df <- lung_data()
    req(!is.null(df[[input$covariate]]))
    
    fmla <- as.formula(paste("Surv(time, status) ~", input$covariate))
    survival::coxph(fmla, data = df, ties = input$ties)
  })
  
  diff_fit <- reactive({
    req(input$rho, lung_data())
    df <- lung_data()
    df$sex <- as.factor(df$sex)
    survival::survdiff(Surv(time, status) ~ sex, data = df, rho = input$rho)
  })
  
  output$hazard_ratio <- renderText({
    fit <- cox_fit()
    req(fit$coefficients)
    hr <- exp(coef(fit)[1])
    req(!is.na(hr))
    round(as.numeric(hr), 4)
  })
  
  output$chisq <- renderText({
    d_fit <- diff_fit()
    req(d_fit$chisq)
    round(as.numeric(d_fit$chisq), 4)
  })
}

shinyApp(ui = ui, server = server)