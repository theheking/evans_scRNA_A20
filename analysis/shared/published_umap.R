# Use the published UMAP (Figure 2A) instead of the one computed in this run.
# UMAP is not reproducible across machines and package versions: the same cells give a rotated or rearranged map, even
# with the same seed. files/published_umap.tsv.gz holds the published coordinates of the 69,541 cells, copied from
# obsm/X_umap of the deposited TNFAIP3_ES_scRNA_processed.h5ad (tools/export_published_umap.py writes it).
# Cells are matched by sample and 16-bp barcode, whatever prefix or suffix the cell names carry.
# The computed UMAP is kept as the "umap.computed" reduction.
use_published_umap <- function(obj, path) {
  if (!file.exists(path)) stop("Published UMAP not found: ", basename(path), ". Make it with tools/export_published_umap.py")
  pub <- read.delim(gzfile(path))
  bc16 <- function(x) sub(".*?([ACGT]{16}).*", "\\1", x, perl = TRUE)
  idx <- match(paste(obj$sample_id, bc16(colnames(obj))), paste(pub$sample_id, bc16(pub$cell_id)))
  if (ncol(obj) != nrow(pub) || anyNA(idx) || anyDuplicated(idx))
    stop("The cells after quality control are not the published cells (", ncol(obj), " here, ", nrow(pub),
         " published, ", sum(is.na(idx)), " unmatched), so the published UMAP cannot be used.")
  emb <- as.matrix(pub[idx, c("umap_1", "umap_2")])
  rownames(emb) <- colnames(obj)
  if ("umap" %in% names(obj@reductions)) {
    old <- Seurat::Embeddings(obj, "umap")
    colnames(old) <- paste0("umapcomputed_", 1:2)
    obj[["umap.computed"]] <- Seurat::CreateDimReducObject(old, key = "umapcomputed_", assay = Seurat::DefaultAssay(obj))
    obj[["umap"]] <- NULL
  }
  obj[["umap"]] <- Seurat::CreateDimReducObject(emb, key = "umap_", assay = Seurat::DefaultAssay(obj))
  message("Using the published UMAP for ", ncol(obj), " cells")
  obj
}
