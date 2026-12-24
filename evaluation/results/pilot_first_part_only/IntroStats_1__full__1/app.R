library(shiny)
library(bslib)
library(IntroStats)

ui <- page_sidebar(
  title = "Two-Sample t Test from Summaries",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  sidebar = sidebar(
    title = "Group 1 Statistics",
    numericInput("mean1", "Group 1 Mean", value = 1