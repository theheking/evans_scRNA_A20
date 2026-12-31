# Write a Seurat object to an AnnData .h5ad file with hdf5r (no SeuratDisk, no Python).
#
# Layout (AnnData on-disk format, readable by anndata/scanpy >= 0.8):
#   X                normalised data ("data" layer), cells x genes, CSR sparse
#   layers/counts    raw counts ("counts" layer), CSR sparse
#   obs              cell metadata (factors/characters/logicals -> categoricals)
#   var              gene names (+ highly_variable if variable features are set)
#   obsm/X_<name>    every reduction (e.g. X_pca, X_harmony, X_umap), dense cells x dims
#
# A Seurat dgCMatrix is genes x cells in compressed-column form, which is exactly cells x genes in
# compressed-row form, so its x/i/p slots are written as data/indices/indptr without any copy.
# hdf5r writes R matrices transposed relative to Python, so dense matrices are written as t(m).

.h5ad_str <- function() {
  t <- hdf5r::H5T_STRING$new(type = "c", size = Inf)
  t$set_cset(hdf5r::h5const$H5T_CSET_UTF8)
  t
}
.h5ad_attr <- function(obj, name, value, scalar = TRUE) {
  sp <- if (scalar) hdf5r::H5S$new("scalar") else hdf5r::H5S$new(dims = length(value), maxdims = length(value))
  if (is.character(value)) invisible(obj$create_attr(name, robj = value, dtype = .h5ad_str(), space = sp))
  else invisible(obj$create_attr(name, robj = value, space = sp))
}
.h5ad_enc <- function(obj, type, version) {
  .h5ad_attr(obj, "encoding-type", type); .h5ad_attr(obj, "encoding-version", version)
}
.h5ad_strings <- function(parent, name, x) {
  d <- parent$create_dataset(name, robj = as.character(x), dtype = .h5ad_str())
  .h5ad_enc(d, "string-array", "0.2.0"); d$close()
}
.h5ad_dense <- function(parent, name, x) {
  d <- parent$create_dataset(name, robj = if (is.matrix(x)) t(x) else x)
  .h5ad_enc(d, "array", "0.2.0"); d$close()
}
.h5ad_dict <- function(parent, name) {
  g <- parent$create_group(name); .h5ad_enc(g, "dict", "0.1.0"); g
}

# dgCMatrix genes x cells -> csr_matrix cells x genes
.h5ad_sparse <- function(parent, name, m) {
  m <- methods::as(m, "CsparseMatrix")
  if (!methods::is(m, "dgCMatrix")) m <- methods::as(m, "generalMatrix")
  g <- parent$create_group(name)
  .h5ad_enc(g, "csr_matrix", "0.1.0")
  .h5ad_attr(g, "shape", as.integer(c(ncol(m), nrow(m))), scalar = FALSE)
  g$create_dataset("data", robj = as.numeric(m@x), chunk_dims = min(length(m@x), 1e6), gzip_level = 4)$close()
  g$create_dataset("indices", robj = as.integer(m@i), chunk_dims = min(length(m@i), 1e6), gzip_level = 4)$close()
  g$create_dataset("indptr", robj = as.numeric(m@p), dtype = hdf5r::h5types$H5T_NATIVE_INT64)$close()
  g$close()
}

.h5ad_dataframe <- function(parent, name, df, index) {
  g <- parent$create_group(name)
  .h5ad_enc(g, "dataframe", "0.2.0")
  .h5ad_attr(g, "_index", "_index")
  .h5ad_attr(g, "column-order", if (ncol(df)) names(df) else character(0), scalar = FALSE)
  .h5ad_strings(g, "_index", index)
  for (cn in names(df)) {
    v <- df[[cn]]
    if (is.logical(v)) v <- factor(ifelse(is.na(v), NA, ifelse(v, "True", "False")), levels = c("False", "True"))
    if (is.character(v)) v <- factor(v)
    if (is.factor(v)) {
      cg <- g$create_group(cn)
      .h5ad_enc(cg, "categorical", "0.2.0"); .h5ad_attr(cg, "ordered", 0L)
      .h5ad_strings(cg, "categories", levels(v))
      codes <- as.integer(v) - 1L; codes[is.na(codes)] <- -1L
      .h5ad_dense(cg, "codes", codes)
      cg$close()
    } else {
      .h5ad_dense(g, cn, if (is.integer(v)) v else as.numeric(v))
    }
  }
  g$close()
}

write_h5ad_seurat <- function(obj, path, assay = "RNA", data_layer = "data", counts_layer = "counts",
                              reductions = SeuratObject::Reductions(obj), overwrite = TRUE) {
  if (file.exists(path)) { if (overwrite) file.remove(path) else stop(path, " exists") }
  a <- obj[[assay]]
  if (inherits(a, "Assay5") && length(SeuratObject::Layers(a, search = data_layer)) > 1) {
    obj[[assay]] <- SeuratObject::JoinLayers(a); a <- obj[[assay]]   # merge split layers (e.g. after integration)
  }
  X      <- SeuratObject::LayerData(obj, assay = assay, layer = data_layer)
  counts <- SeuratObject::LayerData(obj, assay = assay, layer = counts_layer)
  cells  <- colnames(obj); genes <- rownames(X)
  stopifnot(identical(colnames(X), cells), identical(colnames(counts), cells), identical(rownames(counts), genes))

  f <- hdf5r::H5File$new(path, mode = "w"); on.exit(f$close_all())
  .h5ad_enc(f, "anndata", "0.1.0")

  md <- obj@meta.data
  .h5ad_dataframe(f, "obs", md, cells)
  hv <- SeuratObject::VariableFeatures(obj, assay = assay)
  var_df <- if (length(hv)) data.frame(highly_variable = genes %in% hv) else data.frame(row.names = seq_along(genes))
  .h5ad_dataframe(f, "var", var_df, genes)

  .h5ad_sparse(f, "X", X)
  layers <- .h5ad_dict(f, "layers"); .h5ad_sparse(layers, "counts", counts); layers$close()

  obsm <- .h5ad_dict(f, "obsm")
  for (r in reductions) {
    emb <- SeuratObject::Embeddings(obj, reduction = r)[cells, , drop = FALSE]
    .h5ad_dense(obsm, paste0("X_", r), unname(emb))
  }
  obsm$close()
  for (nm in c("obsp", "varm", "varp", "uns")) .h5ad_dict(f, nm)$close()
  invisible(path)
}
