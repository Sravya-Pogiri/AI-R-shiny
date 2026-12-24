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
    df <- df[!is.na(df[[input$covariate]]) & !is.na(df$time) & !is.na(df$status), ]
    
    formula_str <- paste0("Surv(time, status) ~ ", input$covariate)
    f <- as.formula(formula_str)
    
    fit <- survival::coxph(f, data = df, ties = input$ties)
    summary_fit <- summary(fit)
    hr <- summary_fit$conf.int[1, 1]
    hr
  })
  
  survdiff_result <- reactive({
    req(!is.null(input$rho))
    df <- survival::lung
    df <- df[!is.na(df$sex) & !is.na(df$time) & !is.na(df$status), ]
    
    sd_fit <- survival::survdiff(Surv(time, status) ~ sex, data = df, rho = input$rho)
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