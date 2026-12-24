library(shiny)
library(bslib)
library(lmtest)

ui <- page_fluid(
  theme = bs_theme(version = 5, preset = "flatly"),
  titlePanel("Regression diagnostics"),
  sidebarLayout(
    sidebarPanel(
      selectInput("predictor", "Predictor", choices = c("hp", "wt", "disp"), selected = "hp"),
      selectInput("alternative", "Alternative (DW test)", choices = c("greater", "two.sided", "less"), selected = "greater")
    ),
    mainPanel(
      card(
        card_header("Breusch-Pagan Statistic (Studentized)"),
        card_body(
          textOutput("bp_stat")
        )
      ),
      card(
        card_header("Durbin-Watson Test p-value"),
        card_body(
          textOutput("dw_p")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  model <- reactive({
    req(input$predictor)
    formula_str <- paste("mpg ~", input$predictor)
    lm(as.formula(formula_str), data = mtcars)
  })
  
  bp_result <- reactive({
    bptest(model(), studentize = TRUE)
  })
  
  dw_result <- reactive({
    dwtest(model(), alternative = input$alternative)
  })
  
  output$bp_stat <- renderText({
    stat <- bp_result()$statistic
    round(stat, 4)
  })
  
  output$dw_p <- renderText({
    pval <- dw_result()$p.value
    round(pval, 4)
  })
  
}

shinyApp(ui = ui, server = server)