library(shiny)
library(bslib)
library(nphDesign)

# ragg drops small plot text on standard-resolution screens.
options(shiny.useragg = FALSE)

# Weight functions for the weighted log-rank tests; s is pooled survival S(t-).
weight_functions <- list(
  lr   = function(s) rep(1, length(s)),
  fh01 = function(s) 1 - s,
  fh11 = function(s) s * (1 - s)
)
weight_choices <- c("Log-rank" = "lr", "FH(0,1)" = "fh01", "FH(1,1)" = "fh11")

parse_numbers <- function(text) {
  suppressWarnings(as.numeric(trimws(strsplit(text, ",")[[1]])))
}

ui <- page_sidebar(
  title = "NPH Design Analysis",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Study Design Parameters",
    width = 400,
    accordion(
      open = "General Settings",
      accordion_panel(
        "General Settings",
        numericInput("n_subjects", "Total subjects (n)", 300, min = 10),
        numericInput("r_ratio", "Randomization ratio (experimental : control)", 1, min = 0.1, step = 0.1),
        textInput("T_times", "Calendar times of the interim and final analysis (months)", "29, 45.5"),
        numericInput("max_cal_time", "Longest time shown in plots (months)", 50, min = 5)
      ),
      accordion_panel(
        "Survival",
        numericInput("control_median", "Control median (months)", 6.7, min = 0.1),
        numericInput("exp_HR", "Hazard ratio after the delay", 0.536, min = 0.01, max = 10, step = 0.01),
        numericInput("exp_delay", "Delay before the effect starts (months)", 6, min = 0),
        selectInput("crossover_status", "Control patients cross over?", c("No" = "N", "Yes" = "Y")),
        conditionalPanel(
          "input.crossover_status == 'Y'",
          numericInput("crossover_HRx", "Hazard ratio after crossover", 0.8, min = 0.01, max = 10, step = 0.01),
          numericInput("crossover_Tx", "Crossover time (months)", 10, min = 0)
        )
      ),
      accordion_panel(
        "Accrual and Dropout",
        numericInput("accr_A", "Accrual duration (months)", 23, min = 1),
        numericInput("accr_xi", "Accrual power (1 = steady, above 1 = speeds up)", 2, min = 0.1, step = 0.1),
        numericInput("dropout_12m", "Probability of dropout within 12 months", 0, min = 0, max = 0.99, step = 0.01)
      ),
      accordion_panel(
        "Type I Error and Power",
        helpText("Tests are one-sided. For a two-sided 0.05 design, use 0.025."),
        radioButtons("alpha_method", "How to split alpha between analyses",
                     c("Spending function" = "spend", "Enter my own" = "own")),
        conditionalPanel(
          "input.alpha_method == 'spend'",
          numericInput("overall_alpha", "Overall alpha (one-sided)", 0.025, min = 0.0001, max = 0.2, step = 0.005),
          selectInput("sf_type", "Spending function",
                      c("O'Brien-Fleming type" = "LDOF", "Pocock type" = "LDPK", "Gamma family" = "GAMMA")),
          conditionalPanel(
            "input.sf_type == 'GAMMA'",
            numericInput("gamma_param", "Gamma parameter (not 0)", -2, step = 0.5)
          )
        ),
        conditionalPanel(
          "input.alpha_method == 'own'",
          textInput("alpha_values", "Alpha for the interim and final analysis", "0.01, 0.015")
        ),
        numericInput("beta_value", "Type II error (beta)", 0.1, min = 0.01, max = 0.99, step = 0.01),
        helpText("Target power is 1 - beta. It is compared with the power this design achieves.")
      ),
      accordion_panel(
        "Weighted Log-Rank Tests",
        checkboxGroupInput("fws_ia1", "Interim analysis", weight_choices, "lr"),
        checkboxGroupInput("fws_fa", "Final analysis", weight_choices, c("lr", "fh01"))
      )
    ),
    actionButton("run_analysis", "Run Analysis", class = "btn-primary w-100 mt-3")
  ),
  navset_card_tab(
    nav_panel("Results", uiOutput("power_summary"), tableOutput("design_table"), textOutput("assumptions")),
    nav_panel("Design Plots", helpText("The plots take about a minute."), uiOutput("plots_ui"))
  )
)

server <- function(input, output, session) {

  design <- eventReactive(input$run_analysis, {
    T_times <- parse_numbers(input$T_times)
    validate(
      need(length(T_times) == 2 && !anyNA(T_times) && all(T_times > 0) && all(diff(T_times) > 0),
           "Enter two analysis times in increasing order, such as 29, 45.5."),
      need(isTRUE(input$n_subjects >= 10), "Enter at least 10 subjects."),
      need(isTRUE(input$r_ratio > 0), "The randomization ratio must be above 0."),
      need(isTRUE(input$control_median > 0), "The control median must be above 0."),
      need(isTRUE(input$exp_HR > 0), "The hazard ratio must be above 0."),
      need(isTRUE(input$exp_delay >= 0), "The delay cannot be negative."),
      need(isTRUE(input$accr_A > 0) && isTRUE(input$accr_xi > 0), "Accrual duration and power must be above 0."),
      need(isTRUE(input$dropout_12m >= 0 && input$dropout_12m < 1), "Dropout must be from 0 up to, but not including, 1."),
      need(isTRUE(input$beta_value > 0 && input$beta_value < 1), "Beta must be between 0 and 1."),
      need(length(input$fws_ia1) > 0 && length(input$fws_fa) > 0, "Choose at least one test for each analysis.")
    )

    crossover <- list(status = input$crossover_status, HRx = NULL, Tx = NULL)
    if (input$crossover_status == "Y") {
      validate(need(isTRUE(input$crossover_HRx > 0) && isTRUE(input$crossover_Tx > input$exp_delay),
                    "The crossover hazard ratio must be above 0, and crossover must come after the delay."))
      crossover$HRx <- input$crossover_HRx
      crossover$Tx <- input$crossover_Tx
    }

    # finalize.nphDesign uses `alpha` when it is given and ignores the spending
    # function and overall alpha, so only one of the two is ever passed.
    # Two-sided designs with more than one analysis fail inside
    # nphDesign::wlr.power.maxcombo ("object 'U2' not found"), so side is fixed.
    alphabeta <- list(side = 1)
    if (input$alpha_method == "own") {
      alpha <- parse_numbers(input$alpha_values)
      validate(need(length(alpha) == 2 && !anyNA(alpha) && all(alpha > 0) && sum(alpha) < 1,
                    "Enter two positive alpha values, such as 0.01, 0.015."))
      alphabeta$alpha <- alpha
    } else {
      validate(need(isTRUE(input$overall_alpha > 0 && input$overall_alpha < 1), "Overall alpha must be between 0 and 1."))
      alphabeta$overall.alpha <- input$overall_alpha
      alphabeta$sf <- list(type = input$sf_type)
      if (input$sf_type == "GAMMA") {
        validate(need(isTRUE(input$gamma_param != 0), "The gamma parameter cannot be 0."))
        alphabeta$sf$param <- input$gamma_param
      }
    }

    # The package takes dropout as G.ltfu, the chance of having dropped out by
    # month t. It ignores a value named LTFU. Constant dropout rate assumed.
    p12 <- input$dropout_12m
    accr <- list(A = input$accr_A, xi = input$accr_xi, G.ltfu = function(t) 1 - (1 - p12)^(t / 12))

    result <- withProgress(message = "Calculating the design...", value = 0.5, {
      nphDesign::finalize.nphDesign(
        T = T_times, n = input$n_subjects, r = input$r_ratio,
        dist = list(
          control = list(dist = "exponential", median = input$control_median),
          exp = list(HR = input$exp_HR, delay = input$exp_delay),
          crossover = crossover
        ),
        accr = accr, alphabeta = alphabeta,
        f.ws = list(IA1 = unname(weight_functions[input$fws_ia1]), FA = unname(weight_functions[input$fws_fa])),
        show.setting = "Y", non.centrality = "Heetal2021"
      )
    })
    list(result = result, target = 1 - input$beta_value, max_time = input$max_cal_time,
         dropout = p12, tests = c(length(input$fws_ia1), length(input$fws_fa)))
  })

  output$power_summary <- renderUI({
    d <- design()
    power <- d$result$design$overall.power
    met <- power >= d$target
    div(class = paste("alert", if (met) "alert-success" else "alert-warning"),
        strong(sprintf("Overall power: %.1f%%. ", 100 * power)),
        sprintf("This design %s the %.0f%% target.", if (met) "meets" else "does not meet", 100 * d$target))
  })

  output$design_table <- renderTable({
    x <- design()$result$design
    data.frame(
      Analysis = c("Interim", "Final"),
      `Time (months)` = x$T,
      `Expected events` = x$events$events,
      `Information fraction` = x$events$events / x$events$events[2],
      `Alpha spent here` = x$setting$alpha,
      `Z boundary` = x$bounds[, 1],
      `Average hazard ratio` = x$AHR,
      `Power at this analysis` = x$power,
      check.names = FALSE
    )
  }, digits = 4)

  output$assumptions <- renderText({
    sprintf("One-sided tests; exponential control survival; %.0f%% dropout within 12 months at a constant rate in both arms. Power is computed by numerical integration, so the last digit can vary slightly between runs.",
            100 * design()$dropout)
  })

  # display.nphDesign draws 7 plots, one more per analysis, and a p-value
  # boundary plot only when every analysis uses a single test.
  plot_rows <- reactive(ceiling((7 + 2 + all(design()$tests == 1)) / 3))
  output$plots_ui <- renderUI(plotOutput("design_plots", height = paste0(400 * plot_rows(), "px")))
  output$design_plots <- renderPlot({
    d <- design()
    old <- par(mfrow = c(plot_rows(), 3), mar = c(4, 4, 3, 1))
    on.exit(par(old))
    withProgress(message = "Drawing the plots...", value = 0.5, {
      nphDesign::display.nphDesign(nphDesign = d$result, maxT = d$max_time)
    })
  })
}

shinyApp(ui, server)
