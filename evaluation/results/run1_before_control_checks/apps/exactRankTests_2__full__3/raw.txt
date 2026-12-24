library(shiny)
library(bslib)
library(exactRankTests)

ui <- page_sidebar(
  title = "Exact Permutation Test",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Data & Parameters",
    textInput("x_values", "Group X Values", value = "1,2,3,4"),
    helpText("Enter comma-separated whole numbers for sample X."),
    textInput("y_values", "Group Y Values", value = "3,5,6,7,8"),
    helpText("Enter comma-separated whole numbers for sample Y."),
    selectInput("alternative", "Alternative Hypothesis", 
                choices = c("two.sided" = "two.sided", "less" = "less", "greater" = "greater"), 
                selected = "less")
  ),
  navset_card_tab(
    nav_panel(
      "Exact permutation test",
      card(
        card_header("Test Statistic"),
        card_body(
          h3(textOutput("statistic"))
        )
      ),
      card(
        card_header("P-Value"),
        card_body(
          h3(textOutput("p_value"))
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  parsed_data <- reactive({
    x_parsed <- as.numeric(strsplit(input$x_values, ",")[[1]])
    y_parsed <- as.numeric(strsplit(input$y_values, ",")[[1]])
    
    validate(
      need(!any(is.na(x_parsed)), "Group X must contain valid numeric values separated by commas."),
      need(!any(is.na(y_parsed)), "Group Y must contain valid numeric values separated by commas."),
      need(length(x_parsed) > 0, "Group X must have at least one value."),
      need(length(y_parsed) > 0, "Group Y must have at least one value.")
    )
    
    list(x = x_parsed, y = y_parsed)
  })
  
  test_result <- reactive({
    data <- parsed_data()
    exactRankTests::perm.test(
      x = data$x, 
      y = data$y, 
      alternative = input$alternative, 
      exact = TRUE, 
      conf.int = FALSE
    )
  })
  
  output$statistic <- renderText({
    res <- test_result()
    round(res$statistic, 4)
  })
  
  output$p_value <- renderText({
    res <- test_result()
    round(res$p.value, 4)
  })
}

shinyApp(ui = ui, server = server)