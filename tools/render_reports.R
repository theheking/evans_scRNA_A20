#!/usr/bin/env Rscript
# Knit the R Markdown notebooks to HTML for the documentation site.
#
# Before the first run, build the de-identified inputs the notebooks read (in files/, git-ignored) with the
# private script kept outside this repository (prepare_render_inputs.R).
#
# Run from anywhere, on the machine that holds the data and the pipeline results:
#   Rscript tools/render_reports.R                       # all analysis notebooks, in analysis order
#   Rscript tools/render_reports.R analysis/r_analysis/3_analysis.Rmd ...   # only the listed notebooks
#   Rscript tools/render_reports.R --skip-existing       # leave notebooks that already have a report
#   Rscript tools/render_reports.R --pipeline            # also re-knit pipeline/01-04 (re-runs the pipeline: hours)
#
# Each notebook is knitted in its own folder and the HTML goes to reports/<same path>.html, which Read the Docs
# publishes next to the code page for that notebook. Reports are self-contained (figures embedded).
# Without --pipeline, HTML already knitted in pipeline/ (from run_pipeline.sh or RStudio) is copied to
# reports/pipeline/.
#
# Notebooks run in analysis order (1, 2, 3, ... 17). Note: r_analysis/2_clustering_confirmation.Rmd and
# 3_analysis.Rmd rewrite results/objects/03_* and 04_*, the objects the later notebooks read.
# A notebook that fails is reported and skipped; the others still run. The summary goes to
# results/render_log.tsv (git-ignored, as error messages can contain local paths).
#
# Before committing, run:  bash tools/check_identifiers.sh
# Rendered output prints data, file paths and sample names, so check it every time.

# Not knitted for the public site:
#   7_snp_visualisation.Rmd prints individual germline variant calls;
#   15_alignment.Rmd is a stub whose input (alignment_tnf.fa) is not in the project.
NOT_PUBLISHED <- c("analysis/scripts/7_snp_visualisation.Rmd", "analysis/r_analysis/15_alignment.Rmd")

args <- commandArgs(trailingOnly = TRUE)
skip_existing <- "--skip-existing" %in% args
with_pipeline <- "--pipeline" %in% args
args <- setdiff(args, c("--skip-existing", "--pipeline"))

script_path <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
ROOT <- normalizePath(file.path(dirname(script_path), ".."))
setwd(ROOT)
if (Sys.getenv("EVANS_PROJECT_DIR") == "") Sys.setenv(EVANS_PROJECT_DIR = ROOT)

# pandoc: RStudio bundles its own but only tells R about it inside RStudio, so Rscript in Terminal
# often cannot find it. Look in the usual places (RStudio, Quarto, Homebrew) before giving up.
if (!rmarkdown::pandoc_available("2.8")) {
  candidates <- c(Sys.getenv("RSTUDIO_PANDOC"),
                  Sys.glob(c("/Applications/RStudio.app/Contents/Resources/app/quarto/bin/tools/*/pandoc",
                             "/Applications/RStudio.app/Contents/Resources/app/quarto/bin/tools/pandoc",
                             "/Applications/RStudio.app/Contents/Resources/app/bin/pandoc/pandoc",
                             "/Applications/RStudio.app/Contents/MacOS/quarto/bin/tools/pandoc",
                             "/Applications/RStudio.app/Contents/MacOS/pandoc/pandoc",
                             "/Applications/quarto/bin/tools/*/pandoc", "/Applications/quarto/bin/tools/pandoc",
                             "~/Applications/RStudio.app/Contents/Resources/app/quarto/bin/tools/*/pandoc",
                             "/opt/homebrew/bin/pandoc", "/usr/local/bin/pandoc",
                             "C:/Program Files/RStudio/resources/app/bin/quarto/bin/tools/pandoc.exe")))
  candidates <- unique(dirname(candidates[nzchar(candidates) & file.exists(candidates)]))
  for (d in candidates) {
    rmarkdown::find_pandoc(cache = FALSE, dir = d)
    if (rmarkdown::pandoc_available("2.8")) { message("Using pandoc ", rmarkdown::pandoc_version(), " from ", d); break }
  }
  if (!rmarkdown::pandoc_available("2.8"))
    stop("pandoc >= 2.8 not found. Install it (brew install pandoc, or https://pandoc.org/installing.html), ",
         "or point RSTUDIO_PANDOC at the folder that holds it; in RStudio, Sys.getenv(\"RSTUDIO_PANDOC\") shows RStudio's copy.")
}

# Analysis order: by leading number, then name with "_" sorting after the end of a shorter name, so that
# 2_clustering runs before 2_clustering_confirmation whatever the locale.
by_number <- function(f) f[order(as.numeric(sub("^(\\d+).*", "\\1", basename(f))),
                                 tools::file_path_sans_ext(basename(f)), method = "radix")]
notebooks <- if (length(args)) args else
  setdiff(c(if (with_pipeline) sort(Sys.glob("pipeline/*.Rmd")),
            by_number(Sys.glob("analysis/r_analysis/*.Rmd")),
            by_number(Sys.glob("analysis/scripts/*.Rmd"))), NOT_PUBLISHED)
for (d in c("results/figures/monopgen", "results/tables", "results/pseudobulk", "results/objects"))
  dir.create(file.path(ROOT, d), recursive = TRUE, showWarnings = FALSE)
if (!dir.exists(file.path(ROOT, "files")))
  warning("files/ is missing: build the de-identified inputs first (private prepare_render_inputs.R)")

# Pipeline reports already knitted by run_pipeline.sh / RStudio
if (!with_pipeline && !length(args)) for (h in Sys.glob(c("pipeline/0*.html", "results/reports/0*.html"))) {
  out <- file.path(ROOT, "reports", "pipeline", basename(h))
  dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
  if (!file.exists(out) || file.mtime(h) > file.mtime(out)) { file.copy(h, out, overwrite = TRUE); message("== copied ", h) }
}
missing <- notebooks[!file.exists(notebooks)]
if (length(missing)) stop("Not found: ", paste(missing, collapse = ", "))

log <- data.frame(notebook = character(), status = character(), minutes = numeric(), message = character())
for (nb in notebooks) {
  out_html <- file.path(ROOT, "reports", sub("\\.Rmd$", ".html", nb))
  if (skip_existing && file.exists(out_html)) {
    message("== skip (report exists): ", nb)
    log[nrow(log) + 1, ] <- list(nb, "ok (earlier run)", NA, ""); next
  }
  dir.create(dirname(out_html), recursive = TRUE, showWarnings = FALSE)
  message("== rendering ", nb)
  t0 <- Sys.time()
  where <- ""   # knitr reports the failing chunk ("Quitting from <file>:<lines> [<chunk>]") as a message
  res <- tryCatch(withCallingHandlers({
    rmarkdown::render(
      input             = file.path(ROOT, nb),
      output_format     = rmarkdown::html_document(toc = TRUE, toc_float = TRUE, df_print = "paged",
                                                   self_contained = TRUE, code_folding = "show"),
      output_file       = basename(out_html),
      output_dir        = dirname(out_html),
      knit_root_dir     = dirname(file.path(ROOT, nb)),
      intermediates_dir = tempfile("knit_"),
      envir             = new.env(parent = globalenv()),
      quiet             = FALSE)   # prints each chunk as it runs, so long steps show progress
    c("ok", "")
  }, message = function(m) if (grepl("Quitting from", conditionMessage(m))) where <<- trimws(conditionMessage(m))),
  error = function(e) c("failed", paste0(conditionMessage(e), if (nzchar(where)) paste0(" [", sub("^.*Quitting from ", "", where), "]"))))
  mins <- round(as.numeric(difftime(Sys.time(), t0, units = "mins")), 1)
  message("   ", res[1], " (", mins, " min)", if (nzchar(res[2])) paste0(": ", res[2]))
  log[nrow(log) + 1, ] <- list(nb, res[1], mins, gsub("[\t\n]", " ", res[2]))
}

log_path <- file.path(ROOT, "results", "render_log.tsv")
dir.create(dirname(log_path), showWarnings = FALSE)
old <- if (file.exists(log_path)) read.delim(log_path, stringsAsFactors = FALSE) else log[0, ]
log <- rbind(old[!old$notebook %in% log$notebook, ], log)
write.table(log[order(log$notebook), ], log_path, sep = "\t", row.names = FALSE, quote = FALSE)
message("\n", sum(log$status == "ok"), " rendered, ", sum(log$status == "failed"), " failed. Log: results/render_log.tsv")
message("Next: bash tools/check_identifiers.sh")
