# Processing pipeline: FASTQ → demultiplexed cells → processed matrix

All participant samples are referred to by de-identified IDs only (`config/sample_design.csv`):

| Capture | Hashtag | Sample ID | Family member |
|---|---|---|---|
| CAP1 | – | `P1_preSCTx` | Proband, before stem-cell transplant |
| CAP2 | HTO-1 | `BROTHER` | Brother |
| CAP2 | HTO-2 | `MOTHER` | Mother |
| CAP3 | HTO-3 | `FATHER` | Father |
| CAP3 | HTO-4 | `P1_postSCTx` | Proband, after stem-cell transplant |

## Relation to the figure code

This pipeline is a portable re-implementation. The published figures were made by
[`analysis/r_analysis/`](../analysis/README.md), which is the primary route. To match those figures, step 02
replaces its own UMAP with the published coordinates (`use_published_umap: true` in `config.yml`); its computed
UMAP is kept as `umap.computed`. Set the option to `false` to use the recomputed layout.

## Steps

| Step | File | Runs on | Input → output |
|---|---|---|---|
| 00 | `00_cellranger.sh` | HPC | FASTQ → `data/cellranger/CAP*/outs/` (Cell Ranger 8.0.0, Ensembl GRCh38 release 77) |
| 00b | `00b_velocyto.sh` | HPC | Cell Ranger BAMs → `data/velocyto/CAP*.loom` |
| 01 | `01_demultiplexing.Rmd` | R | per-capture matrices → HTO demultiplexing → `01_pbmc_demux.rds` |
| 02 | `02_clustering.Rmd` | R | QC, Harmony integration, clustering, SingleR labels → `02_pbmc_celltype.rds` |
| 03 | `03_celltype_confirmation.Rmd` | R | ScType labels → `03_pbmc_celltype_sctype.rds` |
| 04 | `04_export_processed.Rmd` | R | **`TNFAIP3_ES_scRNA_processed.h5ad`**, `cell_metadata.tsv.gz`, `04_pbmc_celltype_analysis.rds` |
| 05 | `05_velocity.ipynb` | Python | looms + processed matrix → **`TNFAIP3_ES_scRNA_velocity.h5ad`** |

Everything is written to `results/` (git-ignored); reports go to `results/reports/`.

UMAP layouts depend on package versions (Seurat, uwot, irlba), so a re-run on another machine can come out
different even with the same seeds. By default (`use_published_umap: true`) step 02 therefore takes the UMAP
coordinates from the published processed matrix, matched by cell name, so the figures and the UMAP-based label
smoothing are identical to the published analysis. The newly computed UMAP is kept as `umap.computed`. The figure panels
(`analysis/figures/fig_umap.py`) are drawn from the coordinates stored in the published processed matrix, so they
always match the paper.

## Running it

1. **Get the count matrices.** Either run step 00 on the raw FASTQs, or download the per-capture matrices
   (`CAP1_GEX_*`, `CAP2_GEX_HTO_*`, `CAP3_GEX_HTO_*`) from ArrayExpress into one folder. These are the same
   Cell Ranger 8.0.0 matrices (Ensembl GRCh38 release 77, 19,863 genes) used for the published figures.
2. **Point `config.yml` at them** (`data_dir`), or set `EVANS_DATA_DIR`.
3. **Install packages:** `Rscript environment/install_packages.R` and
   `conda env create -f environment/environment_velocity.yml`.
4. **Run:** `./run_pipeline.sh` (all steps) or e.g. `./run_pipeline.sh 01 02`.

Step 01 records the Cell Ranger version, gene count and md5 of every input matrix in
`results/tables/01_input_provenance.csv`, and stops if they are not the expected build
(`expected_cellranger`, `expected_n_genes` in `config.yml`).

Intermediate objects are only re-used when `use_cache: true` and they are newer than their inputs, so
re-running an earlier step always flows through to the later ones.

## Not in this folder

- Raw FASTQs and Cell Ranger BAMs contain genetic data and are not public.
- The private mapping between de-identified IDs and internal sample codes is kept outside the repository.
  `tools/check_identifiers.sh` checks the repository (files, file names and git history) against that private
  list; run `tools/install_git_hook.sh` once to run it before every commit.
