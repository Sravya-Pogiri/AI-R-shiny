# Changes every control in the app, one at a time, and checks the results move.
# Rscript examples/nph_design/test_controls.R        (needs chromote; run from the project folder)
if (dir.exists("evaluation/rlib")) .libPaths(c(normalizePath("evaluation/rlib"), .libPaths()))
library(chromote)
port <- httpuv::randomPort()
px <- processx::process$new("Rscript", c("-e", sprintf("shiny::runApp('examples/nph_design', port=%d, launch.browser=FALSE)", port)), stderr = tempfile(), cleanup_tree = TRUE)
for (i in 1:60) { if (tryCatch({ close(suppressWarnings(url(sprintf("http://127.0.0.1:%d/", port), "r"))); TRUE }, error = function(e) FALSE)) break; Sys.sleep(.5) }
b <- ChromoteSession$new(width = 1300, height = 1500)
js <- function(x) b$Runtime$evaluate(x, returnByValue = TRUE)$result$value
invisible(b$Page$navigate(sprintf("http://127.0.0.1:%d/", port))); Sys.sleep(4)
ids <- jsonlite::fromJSON(js("JSON.stringify([...document.querySelectorAll('.shiny-bound-input')].map(e=>e.id).filter(i=>i&&i!='run_analysis'&&!/accordion|bslib/.test(i)))"))
set <- function(l) for (k in names(l)) js(sprintf("(()=>{const e=document.getElementById('%s');$(e).data('shiny-input-binding').setValue(e,%s);$(e).trigger('change').trigger('input')})()", k, jsonlite::toJSON(l[[k]], auto_unbox = TRUE)))
idle <- function() { ok <- 0; for (i in 1:300) { Sys.sleep(.1); ok <- if (isTRUE(js("!document.documentElement.classList.contains('shiny-busy')"))) ok + 1 else 0; if (ok > 5) break } }
run <- function(l) { set(l); Sys.sleep(.5); js("document.getElementById('run_analysis').click()"); Sys.sleep(.3); idle()
  jsonlite::fromJSON(js("JSON.stringify({sum:document.getElementById('power_summary').innerText,tab:[...document.querySelectorAll('#design_table tbody td')].map(e=>e.innerText),err:[...document.querySelectorAll('.shiny-output-error')].map(e=>e.innerText)})")) }
num <- function(r) c(as.numeric(gsub("%", "", regmatches(r$sum, gregexpr("[0-9.]+(?=%)", r$sum, perl = TRUE))[[1]])) / 100, suppressWarnings(as.numeric(r$tab[!r$tab %in% c("Interim", "Final")])))
moved <- function(a, z) length(num(a)) != length(num(z)) || max(abs(num(a) - num(z))) > 0.0015     # above integration noise
base <- list(n_subjects=300, r_ratio=1, T_times="29, 45.5", control_median=6.7, exp_HR=.536, exp_delay=6, crossover_status="N", crossover_HRx=.8, crossover_Tx=10, accr_A=23, accr_xi=2, dropout_12m=0, alpha_method="spend", overall_alpha=.025, sf_type="LDOF", gamma_param=-2, alpha_values="0.01, 0.015", beta_value=.1, fws_ia1=I("lr"), fws_fa=I(c("lr","fh01")))
cases <- list(n_subjects=list(n_subjects=400), r_ratio=list(r_ratio=2), T_times=list(T_times="25, 45.5"), control_median=list(control_median=8), exp_HR=list(exp_HR=.6), exp_delay=list(exp_delay=3), crossover_status=list(crossover_status="Y"), accr_A=list(accr_A=18), accr_xi=list(accr_xi=1), dropout_12m=list(dropout_12m=.2), overall_alpha=list(overall_alpha=.05), sf_type=list(sf_type="LDPK"), beta_value=list(beta_value=.2), fws_ia1=list(fws_ia1=I("fh01")), fws_fa=list(fws_fa=I("lr")), alpha_method=list(alpha_method="own"))
nested <- list(crossover_HRx=list(list(crossover_status="Y"), list(crossover_HRx=1.2)), crossover_Tx=list(list(crossover_status="Y"), list(crossover_Tx=15)), gamma_param=list(list(sf_type="GAMMA"), list(gamma_param=1)), alpha_values=list(list(alpha_method="own"), list(alpha_values="0.005, 0.02")))
bad <- character(); say <- function(k, ok, r) { cat(sprintf("  %s  %-17s %s\n", if (ok) "PASS" else "FAIL", k, sub("\n.*", "", r$sum))); if (!ok) bad <<- c(bad, k) }
r0 <- run(base); cat("Default:", r0$sum, "\n"); print(matrix(r0$tab, 2, byrow = TRUE)); stopifnot(!length(r0$err))
again <- run(base); cat("  repeat run counts as unchanged:", !moved(r0, again), "\n")
for (k in names(cases)) { r <- run(modifyList(base, cases[[k]])); say(k, moved(r0, r) && !length(r$err), r) }
for (k in names(nested)) { p <- modifyList(base, nested[[k]][[1]]); a <- run(p); r <- run(modifyList(p, nested[[k]][[2]])); say(k, moved(a, r) && !length(r$err), r) }
r <- run(modifyList(base, list(T_times = "45.5"))); ok <- any(grepl("two analysis times", r$err)); cat("  bad input gives a clear message:", ok, "\n"); if (!ok) bad <- c(bad, "validation")
untested <- setdiff(ids, c(names(cases), names(nested), "max_cal_time")); cat("Controls not covered:", if (length(untested)) untested else "none (max_cal_time only sets the plot range)", "\n")
# plots, including the longer plot range
invisible(run(modifyList(base, list(fws_fa = I("lr"), max_cal_time = 60)))); invisible(js("[...document.querySelectorAll('[data-bs-toggle=tab]')].find(e=>e.innerText.includes('Plots')).click()")); Sys.sleep(1)
for (i in 1:120) { if (isTRUE(js("!!document.querySelector('#design_plots img')"))) break; Sys.sleep(.5) }; idle()
f <- commandArgs(TRUE)[1]; if (!is.na(f)) invisible(b$screenshot(f, selector = "#design_plots", show = FALSE))
invisible(b$close()); invisible(px$kill_tree())
if (length(bad) || length(untested)) { cat("FAILED:", bad, untested, "\n"); quit(status = 1) }; cat("Every control changes the results.\n")
