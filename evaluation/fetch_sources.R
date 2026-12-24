# Downloads the source of each evaluated package at exactly the installed version.
dir <- commandArgs(TRUE)[1]
for (p in c("survival","pROC","boot","lmtest","maxstat","exactRankTests")) {
  v <- packageDescription(p)$Version; f <- sprintf("%s_%s.tar.gz", p, v); out <- file.path(dir, f)
  if (file.exists(out)) next
  for (u in c(sprintf("https://cloud.r-project.org/src/contrib/%s", f),
              sprintf("https://cloud.r-project.org/src/contrib/Archive/%s/%s", p, f))) {
    ok <- tryCatch(suppressWarnings(download.file(u, out, quiet=TRUE, mode="wb")) == 0, error=function(e) FALSE)
    if (ok) break else unlink(out)
  }
}
for (p in c("IntroStats","HypothesisTesting","nphDesign")) {
  d <- packageDescription(p); out <- file.path(dir, sprintf("%s_%s.tar.gz", p, d$Version))
  cat(p, d$RemoteUsername, d$RemoteRepo, d$RemoteSha, "\n")
  if (!file.exists(out) && !is.null(d$RemoteSha))
    tryCatch(download.file(sprintf("https://codeload.github.com/%s/%s/tar.gz/%s", d$RemoteUsername, d$RemoteRepo, d$RemoteSha), out, quiet=TRUE, mode="wb"), error=function(e) message(p, ": ", conditionMessage(e)))
}
