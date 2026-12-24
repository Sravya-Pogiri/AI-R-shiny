library(shiny)
library(bslib)
library(exactRankTests)

ui <- page_sidebar(
  title = "Exact Permutation Test",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Data Inputs",
    textInput("x_values", "Sample X (comma-separated integers)", value = "1,2,3,4"),
    textInput("y_values", "Sample Y (comma-separated integers)", value = "3,5,6,7,8"),
    selectInput("alternative", "Alternative Hypothesis",
                choices = c("two.sided", "less", "greater"),
                selected = "less"),
    helpText("Results update automatically when inputs change.")
  ),
  layout_columns(
    col_widths = c(6, 6),
    card(
      card_header("Test Statistic"),
      card_body(
        div(style = "font-size: 2rem; font-weight: bold; text-align: center;",
            textOutput("statistic", inline = TRUE))
      )
    ),
    card(
      card_header("P-Value"),
      card_body(
        div(style = "font-size: 2rem; font-weight: bold; text-align: center;",
            textOutput("p_value", inline = TRUE))
      )
    )
  )
)

server <- function(input, output, session) {
  
  parsed_data <- reactive({
    x_raw <- suppressWarnings(as.numeric(strsplit(input$x_values, ",")[[1]]))
    y_raw <- suppressWarnings(as.numeric(strsplit(input$y_values, ",")[[1]]))
    
    validate(
      need(!any(is.na(x_raw)), "Please enter valid comma-separated numbers for Sample X."),
      need(!any(is.na(y_raw)), "Please enter valid comma-separated numbers for Sample Y."),
      need(length(x_raw) > 0, "Sample X must contain at least one value."),
      need(length(y_raw) > 0, "Sample Y must contain at least one value.")
    )
    
    list(x = x_raw, y = y_raw)
  })
  
  test_result <- reactive({
    dat <- parsed_data()
    exactRankTests::perm.test(
      dat$x,
      dat$y,
      alternative = input$alternative,
      exact = TRUE,
      conf.int = FALSE
    )
  })
  
  output$statistic <- renderText({
    res <- test_result()
    req(res$statistic)
    round(as.numeric(res$statistic), 4)
  })
  
  output$p_value <- renderText({
    res <- test_result()
    req(res$p.value)
    round(as.numeric(res$p.value), 4)
  })
}

shinyApp(ui = ui, server = server)