library(shiny)
library(bslib)
library(exactRankTests)

ui <- page_sidebar(
  title = "Exact Permutation Test (exactRankTests)",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Data Inputs",
    textInput("x_values", "Sample X (comma-separated integers)", value = "1,2,3,4"),
    textInput("y_values", "Sample Y (comma-separated integers)", value = "3,5,6,7,8"),
    selectInput("alternative", "Alternative Hypothesis",
                choices = c("two.sided" = "two.sided", "less" = "less", "greater" = "greater"),
                selected = "less"),
    helpText("Results update automatically when inputs change.")
  ),
  navset_card_tab(
    nav_panel(
      "Exact permutation test",
      card_header("Test Results"),
      layout_columns(
        col_widths = c(6, 6),
        value_box(
          title = "Test Statistic",
          value = textOutput("statistic"),
          showcase = bsicons::bs_icon("calculator"),
          theme = "primary"
        ),
        value_box(
          title = "P-Value",
          value = textOutput("p_value"),
          showcase = bsicons::bs_icon("graph-up"),
          theme = "info"
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  parsed_data <- reactive({
    x_vec <- suppressWarnings(as.numeric(strsplit(input$x_values, ",")[[1]]))
    y_vec <- suppressWarnings(as.numeric(strsplit(input$y_values, ",")[[1]]))
    
    validate(
      need(length(x_vec) > 0 && !any(is.na(x_vec)), "Please enter valid numeric values for Sample X."),
      need(length(y_vec) > 0 && !any(is.na(y_vec)), "Please enter valid numeric values for Sample Y.")
    )
    
    list(x = x_vec, y = y_vec)
  })
  
  test_result <- reactive({
    data <- parsed_data()
    req(data$x, data$y, input$alternative)
    
    res <- tryCatch({
      exactRankTests::perm.test(
        data$x,
        data$y,
        alternative = input$alternative,
        exact = TRUE,
        conf.int = FALSE
      )
    }, error = function(e) {
      NULL
    })
    
    res
  })
  
  output$statistic <- renderText({
    res <- test_result()
    validate(need(!is.null(res), "Computation error or invalid inputs."))
    stat_val <- res$statistic
    if (is.null(stat_val)) return("N/A")
    format(round(as.numeric(stat_val), 4), nsmall = 4)
  })
  
  output$p_value <- renderText({
    res <- test_result()
    validate(need(!is.null(res), "Computation error or invalid inputs."))
    p_val <- res$p.value
    if (is.null(p_val)) return("N/A")
    format(round(as.numeric(p_val), 4), nsmall = 4)
  })
}

shinyApp(ui, server)