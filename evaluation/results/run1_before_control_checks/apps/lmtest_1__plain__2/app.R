library(shiny)
library(bslib)
library(lmtest)

ui <- page_fluid(
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  titlePanel("Regression diagnostics"),
  sidebarLayout(
    sidebarPanel(
      selectInput("predictor", "Predictor:", 
                  choices = c("hp", "wt", "disp"), 
                  selected = "hp"),
      selectInput("alternative", "DW Alternative:", 
                  choices = c("greater", "two.sided", "less"), 
                  selected = "greater")
    ),
    mainPanel(
      card(
        card_header("Breusch-Pagan Statistic (Studentized)"),
        card_body(
          textOutput("bp_stat")
        )
      ),
      card(
        card_header("Durbin-Watson p-value"),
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
  
  output$bp_stat <- renderText({
    mod <- model()
    bp <- bptest(mod, studentize = TRUE)
    round(bp$statistic, 4)
  })
  
  output$dw_p <- renderText({
    mod <- model()
    dw <- dwtest(mod, alternative = input$alternative)
    round(dw$p.value, 4)
  })
  
}

shinyApp(ui = ui, server = server)