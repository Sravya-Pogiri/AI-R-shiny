library(shiny)
library(bslib)
library(lmtest)

ui <- page_sidebar(
  title = "Granger Causality Analysis",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Model Parameters",
    selectInput("cause", "Cause Series", choices = c("chicken", "egg"), selected = "chicken"),
    numericInput("order", "Lag Order", value = 3, min = 1, max = 10, step = 1),
    helpText("Select the direction and lag order to test for Granger causality using the ChickEgg dataset.")
  ),
  navset_card_tab(
    nav_panel(
      "Granger Causality",
      card(
        card_header("Test Summary"),
        verbatimTextOutput("summary")
      ),
      layout_columns(
        col_widths = c(6, 6),
        card(
          card_header("F Statistic"),
          div(style = "font-size: 28px; font-weight: bold; text-align: center; padding: 20px;",
              textOutput("f_stat"))
        ),
        card(
          card_header("p-value"),
          div(style = "font-size: 28px; font-weight: bold; text-align: center; padding: 20px;",
              textOutput("p_value"))
        )
      )
    ),
    nav_panel(
      "Dataset Preview",
      card(
        card_header("ChickEgg Data"),
        DT::dataTableOutput("data_table")
      )
    )
  )
)

server <- function(input, output, session) {
  
  data(ChickEgg, package = "lmtest")
  
  granger_result <- reactive({
    req(input$cause, input$order)
    
    # Construct formula based on user selection
    form <- if (input$cause == "chicken") {
      egg ~ chicken
    } else {
      chicken ~ egg
    }
    
    # Call lmtest::grangertest as documented
    tryCatch({
      lmtest::grangertest(form, order = input$order, data = ChickEgg)
    }, error = function(e) {
      NULL
    })
  })
  
  output$summary <- renderPrint({
    res <- granger_result()
    req(res)
    print(res)
  })
  
  output$f_stat <- renderText({
    res <- granger_result()
    req(res)
    # Extract F / Wald statistic from anova table
    stat_val <- res$`F`
    if (is.null(stat_val)) {
      stat_val <- res$`Pr(>F)`
    }
    # Usually the second row contains the test comparison
    f_val <- res$F[2]
    if (is.null(f_val) || is.na(f_val)) {
      # Fallback if structure varies slightly
      f_val <- res[nrow(res), "F"]
    }
    if (is.null(f_val) || is.na(f_val)) {
      return("N/A")
    }
    format(round(as.numeric(f_val), 4), nsmall = 4)
  })
  
  output$p_value <- renderText({
    res <- granger_result()
    req(res)
    p_val <- res$`Pr(>F)`[2]
    if (is.null(p_val) || is.na(p_val)) {
      p_val <- res[nrow(res), "Pr(>F)"]
    }
    if (is.null(p_val) || is.na(p_val)) {
      return("N/A")
    }
    format(round(as.numeric(p_val), 4), nsmall = 4)
  })
  
  output$data_table <- DT::renderDataTable({
    DT::datatable(as.data.frame(ChickEgg), options = list(pageLength = 10, scrollX = TRUE))
  })
}

shinyApp(ui, server)