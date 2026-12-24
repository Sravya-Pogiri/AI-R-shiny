library(shiny)
library(bslib)
library(exactRankTests)

ui <- page_sidebar(
  title = "Exact Permutation Test",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Data & Parameters",
    textInput("x_values", "Sample X (comma-separated integers):", value = "1,2,3,4"),
    textInput("y_values", "Sample Y (comma-separated integers):", value = "3,5,6,7,8"),
    selectInput("alternative", "Alternative Hypothesis:",
                choices = c("two.sided", "less", "greater"),
                selected = "less"),
    helpText("Results update automatically upon changing inputs.")
  ),
  card(
    card_header("Test Results"),
    layout_column_wrap(
      width = 1/2,
      value_box(
        title = "Test Statistic",
        value = textOutput("statistic"),
        theme = "primary"
      ),
      value_box(
        title = "p-value",
        value = textOutput("p_value"),
        theme = "info"
      )
    )
  )
)

server <- function(input, output, session) {
  
  parsed_data <- reactive({
    x_vec <- suppressWarnings(as.numeric(strsplit(input$x_values, ",")[[1]]))
    y_vec <- suppressWarnings(as.numeric(strsplit(input$y_values, ",")[[1]]))
    
    validate(
      need(!any(is.na(x_vec)), "Please enter valid numbers for Sample X."),
      need(!any(is.na(y_vec)), "Please enter valid numbers for Sample Y."),
      need(length(x_vec) > 0, "Sample X must contain at least one value."),
      need(length(y_vec) > 0, "Sample Y must contain at least one value.")
    )
    
    list(x = as.integer(x_vec), y = as.integer(y_vec))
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