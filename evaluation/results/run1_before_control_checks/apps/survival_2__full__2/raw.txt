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
    numericInput("rho", "Rho (survdiff)", value = 0, step = 0.5)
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
  
  lung_data <- reactive({
    data(lung)
    lung
  })
  
  cox_fit <- reactive({
    df <- lung_data()
    req(input$covariate, input$ties)
    
    formula_str <- paste0("Surv(time, status) ~ ", input$covariate)
    f <- as.formula(formula_str)
    
    survival::coxph(f, data = df, ties = input$ties)
  })
  
  surv_diff <- reactive({
    df <- lung_data()
    req(!is.null(input$rho))
    
    survival::survdiff(Surv(time, status) ~ sex, data = df, rho = input$rho)
  })
  
  output$hazard_ratio <- renderText({
    fit <- cox_fit()
    req(fit$coefficients)
    hr <- exp(fit$coefficients[1])
    round(as.numeric(hr), 4)
  })
  
  output$chisq <- renderText({
    sd <- surv_diff()
    req(sd$chisq)
    round(as.numeric(sd$chisq), 4)
  })
  
}

shinyApp(ui = ui, server = server)