# R packages for steps 01-04. After a successful run, record the exact versions with
#   renv::init(bare = TRUE); renv::snapshot()      (writes renv.lock - commit it)
# or commit results/reports/R_sessionInfo.txt to pipeline/environment/.
if (is.null(getOption("repos")) || getOption("repos")[["CRAN"]] %in% c("", "@CRAN@"))
  options(repos = c(CRAN = "https://cloud.r-project.org"))
options(timeout = max(600, getOption("timeout")))

cran <- c("Seurat", "SeuratObject", "harmony", "igraph", "ggvenn", "ggpubr", "pheatmap", "viridis", "openxlsx",
          "dplyr", "tidyr", "plyr", "FNN", "scCustomize", "knitr", "rmarkdown", "ggalluvial", "HGNChelper",
          "yaml", "data.table", "R.utils", "hdf5r", "remotes", "BiocManager")
install.packages(setdiff(cran, rownames(installed.packages())))
BiocManager::install(c("celldex", "SingleR"), update = FALSE)
