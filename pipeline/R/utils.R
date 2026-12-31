# Shared helpers for the pipeline notebooks. Source from the pipeline/ folder.

load_config <- function(path = "config.yml") {
  cfg <- yaml::read_yaml(path)
  path_keys <- c("data_dir", "cellranger_dir", "velocyto_dir", "sample_design", "hto_feature_ref",
                 "ig_tr_genes", "results_dir", "identifier_blocklist")
  for (k in path_keys) {
    env <- Sys.getenv(paste0("EVANS_", toupper(k)))
    if (nzchar(env)) cfg[[k]] <- env
    if (!is.null(cfg[[k]])) cfg[[k]] <- normalizePath(path.expand(cfg[[k]]), mustWork = FALSE)
  }
  cfg$objects_dir   <- file.path(cfg$results_dir, "objects")
  cfg$processed_dir <- file.path(cfg$results_dir, "processed")
  cfg$tables_dir    <- file.path(cfg$results_dir, "tables")
  cfg$figures_dir   <- file.path(cfg$results_dir, "figures")
  for (d in c(cfg$objects_dir, cfg$processed_dir, cfg$tables_dir, cfg$figures_dir))
    dir.create(d, recursive = TRUE, showWarnings = FALSE)
  cfg
}

obj_path <- function(cfg, name) file.path(cfg$objects_dir, name)
fig_path <- function(cfg, name) file.path(cfg$figures_dir, name)
tab_path <- function(cfg, name) file.path(cfg$tables_dir, name)

# Re-use a cached object only when asked to AND it is newer than every input,
# so a re-run upstream step is never silently ignored.
cached <- function(path, inputs, expr, use_cache = FALSE) {
  inputs <- inputs[file.exists(inputs)]
  fresh <- file.exists(path) && all(file.mtime(path) > file.mtime(inputs))
  if (isTRUE(use_cache) && fresh) {
    message("Re-using cached ", basename(path))
    return(readRDS(path))
  }
  obj <- force(expr)
  saveRDS(obj, path)
  obj
}

# Locate the three files of one capture's filtered matrix.
capture_files <- function(cfg, capture) {
  for (pre in file.path(cfg$data_dir, paste0(capture, c("_GEX_", "_GEX_HTO_")))) {
    f <- paste0(pre, c("matrix.mtx.gz", "barcodes.tsv.gz", "features.tsv.gz"))
    if (all(file.exists(f))) return(setNames(f, c("matrix", "barcodes", "features")))
  }
  d <- file.path(cfg$cellranger_dir, capture, "outs", "filtered_feature_bc_matrix")
  f <- file.path(d, c("matrix.mtx.gz", "barcodes.tsv.gz", "features.tsv.gz"))
  if (all(file.exists(f))) return(setNames(f, c("matrix", "barcodes", "features")))
  stop("No filtered matrix found for ", capture, " in data_dir or cellranger_dir")
}

# Provenance of one capture: Cell Ranger version, dimensions, file date and md5.
capture_provenance <- function(cfg, capture) {
  f <- capture_files(cfg, capture)
  hdr <- readLines(gzfile(f[["matrix"]]), n = 5)
  meta <- hdr[startsWith(hdr, "%metadata_json")]
  ver <- if (length(meta)) sub('.*"software_version": *"([^"]+)".*', "\\1", meta) else NA_character_
  dims <- as.numeric(strsplit(hdr[!startsWith(hdr, "%")][1], " ")[[1]])
  ft <- data.table::fread(f[["features"]], header = FALSE)
  data.frame(capture = capture, cellranger = ver,
             gex_features = sum(ft$V3 == "Gene Expression"), other_features = sum(ft$V3 != "Gene Expression"),
             barcodes = dims[2], matrix_modified = format(file.mtime(f[["matrix"]]), "%Y-%m-%d"),
             md5 = unname(tools::md5sum(f[["matrix"]])), stringsAsFactors = FALSE)
}

check_provenance <- function(cfg, prov) {
  # Files re-written for deposition may lack the version line (NA); the gene count still identifies the build.
  if (!is.null(cfg$expected_cellranger) && any(!is.na(prov$cellranger) & prov$cellranger != cfg$expected_cellranger))
    stop("Matrices are not from ", cfg$expected_cellranger, " - point data_dir at the current Cell Ranger output.")
  if (!is.null(cfg$expected_n_genes) && any(prov$gex_features != cfg$expected_n_genes))
    stop("Matrices do not have ", cfg$expected_n_genes, " genes - point data_dir at the current Cell Ranger output.")
  invisible(TRUE)
}

# Read one capture as a list of matrices by feature type; cells are named <capture>_<barcode>.
read_capture <- function(cfg, capture) {
  f <- capture_files(cfg, capture)
  tmp <- file.path(tempdir(), capture); dir.create(tmp, showWarnings = FALSE)
  std <- c(matrix = "matrix.mtx.gz", barcodes = "barcodes.tsv.gz", features = "features.tsv.gz")
  for (n in names(f)) {
    dst <- file.path(tmp, std[[n]]); unlink(dst)
    if (!suppressWarnings(file.symlink(f[[n]], dst))) file.copy(f[[n]], dst)
  }
  m <- Seurat::Read10X(tmp)
  unlink(tmp, recursive = TRUE)
  if (!is.list(m)) m <- list(`Gene Expression` = m)
  lapply(m, function(x) { colnames(x) <- paste0(capture, "_", colnames(x)); x })
}

# Count matches of the private blocklist in a character vector (values are never printed).
blocklist_hits <- function(cfg, x) {
  bl <- cfg$identifier_blocklist
  if (is.null(bl) || !file.exists(bl)) return(NA_integer_)
  pat <- trimws(readLines(bl, warn = FALSE)); pat <- pat[nzchar(pat) & !startsWith(pat, "#")]
  if (!length(pat)) return(0L)
  re <- paste0("(^|[^A-Za-z])(", paste(pat, collapse = "|"), ")([^A-Za-z]|$)")
  sum(grepl(re, unique(as.character(x)), perl = TRUE))
}

# Cell names and UMAP coordinates stored in a published .h5ad (AnnData or SeuratDisk encoding).
read_published_umap <- function(path) {
  f <- hdf5r::H5File$new(path, mode = "r"); on.exit(f$close_all())
  obs <- f[["obs"]]
  idx <- if (obs$attr_exists("_index")) hdf5r::h5attr(obs, "_index") else "_index"
  cells <- as.character(obs[[idx]]$read())
  um <- f[["obsm"]][["X_umap"]]$read()
  if (nrow(um) != length(cells)) um <- t(um)            # hdf5r returns the matrix transposed
  um <- um[, 1:2, drop = FALSE]
  dimnames(um) <- list(cells, c("umap_1", "umap_2"))
  um
}

# Replace an object's UMAP with the published coordinates (the computed one is kept as "umap.computed").
use_published_umap <- function(obj, path) {
  pub <- read_published_umap(path)
  missing_here <- setdiff(rownames(pub), colnames(obj)); missing_pub <- setdiff(colnames(obj), rownames(pub))
  if (length(missing_here) || length(missing_pub))
    stop(length(missing_pub), " cells of this run are not in the published matrix and ", length(missing_here),
         " published cells are not in this run, so the published UMAP cannot be used. ",
         "The input matrices or QC differ from the published run.")
  computed <- obj[["umap"]]
  obj[["umap.computed"]] <- Seurat::CreateDimReducObject(Seurat::Embeddings(computed), key = "umapcomputed_",
                                                         assay = Seurat::DefaultAssay(obj))
  emb <- pub[colnames(obj), , drop = FALSE]
  colnames(emb) <- paste0(Seurat::Key(computed), 1:2)
  obj[["umap"]] <- Seurat::CreateDimReducObject(emb, key = Seurat::Key(computed), assay = Seurat::DefaultAssay(obj))
  obj
}
