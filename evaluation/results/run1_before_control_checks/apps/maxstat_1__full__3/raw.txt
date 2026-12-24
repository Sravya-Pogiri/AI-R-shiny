library(shiny)
library(bslib)
library(survival)
library(maxstat)

ui <- page_sidebar(
  title = "Survival Cutpoint Finder",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Analysis Parameters",
    selectInput("marker", "Marker", choices = c("MGE", "IPI"), selected = "MGE"),
    selectInput("pmethod", "P-value Approximation", choices = c("Lau92" = "Lau92", "Lau94" = "Lau94", "HL" = "HL"), selected = "Lau92")
  ),
  layout_columns(
    col_widths = c(12),
    card(
      card_header("Maximally Selected Log-Rank Statistics"),
      layout_columns(
        col_widths = c(6, 6),
        value_box(
          title = "Estimated Cutpoint",
          value = textOutput("cutpoint"),
          showcase = bsicons::bs_icon("scissors"),
          theme = "primary"
        ),
        value_box(
          title = "P-value",
          value = textOutput("p_value"),
          showcase = bsicons::bs_icon("graph-up"),
          theme = "info"
        )
      )
    ),
    card(
      card_header("Cutpoint Plot"),
      full_screen = TRUE,
      plotOutput("main_plot", height = "500px")
    )
  )
)

server <- function(input, output, session) {
  
  mstat_result <- reactive({
    req(input$marker, input$pmethod)
    
    formula_str <- paste0("Surv(time, cens) ~ ", input$marker)
    formula_obj <- as.formula(formula_str)
    
    maxstat::maxstat.test(
      formula = formula_obj,
      data = DLBCL,
      smethod = "LogRank",
      pmethod = input$pmethod
    )
  })
  
  output$cutpoint <- renderText({
    res <- mstat_result()
    est <- res$estimate
    if (is.null(est)) {
      return("N/A")
    }
    # If estimate is named or a vector, grab the value for the selected marker
    val <- if (!is.null(names(est))) est[input$marker] else est
    if (is.null(val) || is.na(val)) return("N/A")
    format(round(as.numeric(val), 4), nsmall = 4)
  })
  
  output$p_value <- renderText({
    res <- mstat_result()
    p_val <- res$p.value
    if (is.null(p_val)) {
      return("N/A")
    }
    # If p.value is a vector, find the one corresponding to the marker
    val <- if (!is.null(names(p_val))) p_val[input$marker] else p_val
    if (is.null(val) || is.na(val)) return("N/A")
    format(round(as.numeric(val), 4), nsmall = 4)
  })
  
  output$main_plot <- renderPlot({
    res <- mstat_result()
    plot(res)
  }, res = 96)
  
}

shinyApp(ui, server)