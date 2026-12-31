# Downstream analyses

Code for the analyses and figures. It is the original analysis code with:
- participant codes replaced by the de-identified sample IDs (`P1_preSCTx`, `P1_postSCTx`, `MOTHER`, `BROTHER`, `FATHER`; captures `CAP1`–`CAP3`);
- the `sample_name` column renamed `sample_id`, as in the processed matrix;
- personal and HPC paths replaced by settings;
- notebook outputs removed.

The analysis logic is unchanged.

## This is the primary route to the figures

The notebooks in `r_analysis/` produced the published panels. Where they differ from `pipeline/`, these
notebooks are authoritative. `r_analysis/2_clustering.Rmd` loads the cached Harmony object and SingleR
predictions that gave the published UMAP; `pipeline/02_clustering.Rmd` reuses those UMAP coordinates
(see the top-level README).

| Figure panel | Notebook |
|---|---|
| S1A–B | `r_analysis/1_demultiplexing.Rmd` |
| Fig 2A, S1C–E, S2A–B, S2E | `r_analysis/2_clustering.Rmd` (Fig 2A panels also `figures/fig_umap.py`) |
| S2D | `r_analysis/2_clustering_confirmation.Rmd`, `r_analysis/3_analysis.Rmd` |
| Fig 2B, 4B, 4C, 4D, S9B–C | `r_analysis/14_analysis.Rmd` (4D also `17_analysis.Rmd`) |
| Fig 2C, 3C, 3H, S2C, S6B | `r_analysis/4_whippet_gene.Rmd` |
| Fig 3B | `scripts/1_transcripts_tnf.Rmd` |
| S6A | `scripts/7_snp_visualisation.Rmd` (allele-specific expression section) |
| Fig 4A | `r_analysis/3_analysis.Rmd` |
| Fig 4E, S8A–C | `r_analysis/3_differential_expression.Rmd` |
| Fig 5A–E | `r_analysis/5_spectra_test.Rmd` |
| S9A | `scripts/8_velocyto.ipynb` |

Colours come from `R/palettes.R` (R) and `figures/palettes.py` (Python), so a value has the same colour in
every panel.

## Knitting the notebooks (rendered reports)

The documentation site links each notebook to its knitted HTML report in `reports/`. To make them:

1. Build the inputs the notebooks read, in `files/` (git-ignored), with the private script kept outside the
   repository (`prepare_render_inputs.R`). It links or copies each input from the original project folder and
   replaces participant codes with the de-identified sample IDs, then checks every output.
2. `Rscript tools/render_reports.R` knits the notebooks in analysis order into `reports/`. Failures are listed
   in `results/render_log.tsv`; the other notebooks still run.
3. `bash tools/check_identifiers.sh` must say PASS before `reports/` is committed.

`scripts/7_snp_visualisation.Rmd` is not knitted for the site because it prints individual germline variant
calls, and `r_analysis/15_alignment.Rmd` is a stub without its input.

## Inputs

The R notebooks read the objects written by [`pipeline/`](../pipeline/README.md):

| Object | Made by |
|---|---|
| `results/objects/03_pbmc_celltype_sctype.rds` | `pipeline/03_celltype_confirmation.Rmd` |
| `results/objects/04_pbmc_celltype_analysis.rds` | `pipeline/04_export_processed.Rmd` |
| `results/processed/TNFAIP3_ES_scRNA_processed.h5ad` | `pipeline/04_export_processed.Rmd` |

Paths are relative to `PROJECT_DIR`. It defaults to the repository root; set the `EVANS_PROJECT_DIR`
environment variable to use another folder. Other inputs (public datasets, GWAS catalogue files, gene sets)
are expected under `PROJECT_DIR/files/`.

The HPC scripts in `scripts/` need these variables set before running. Each script stops with a message if one
is missing:

| Variable | Meaning |
|---|---|
| `PROJECT_DIR` | project folder on the cluster (Cell Ranger outputs, `files/`, `out/`) |
| `SCRATCH_DIR` | tools (`bin/`) and references (`reference/`) |
| `DATA_DIR` | large references (`reference/`: 1000 Genomes panel, dbSNP, GENCODE FASTA) |
| `SHARED_DATA_DIR` | Whippet genome index (`genomes/`) |

## Contents

### `scripts/`: HPC and preprocessing

| File | Purpose |
|---|---|
| `1_*` | Cell Ranger: see `pipeline/00_cellranger.sh` |
| `1_transcripts_tnf.Rmd` | TNFAIP3 transcript structure |
| `2_samtools_merge.sh`, `2_pseudobulk_seperate.sh` | Merge BAMs, split into per-sample/cell-type pseudobulk BAMs, Whippet quantification |
| `3_bam_visualise.sh` | Coverage tracks for the TNFAIP3 locus |
| `4_whippet_pseudobulk*.sh` | Whippet splicing quantification and delta-PSI on pseudobulks |
| `5_*`, `6_scrna_mono.sh`, `6_Monopgen/` | Germline variant calling from scRNA-seq reads (Monopogen), phasing, GWAS overlap |
| `7_snp_visualisation.Rmd` | Variant visualisation |
| `8_velocyto*` | RNA velocity: see `pipeline/00b_velocyto.sh` and `pipeline/05_velocity.ipynb` |
| `9_machinelearning.ipynb` | 5′ UTR translation-efficiency prediction |
| `atac/1_qc.Rmd` | Multiome ATAC QC |

### `figures/`

| File | Purpose |
|---|---|
| `fig_umap.py` | UMAP panels (family member, cell type, fine cell type), drawn from the coordinates in `TNFAIP3_ES_scRNA_processed.h5ad`. Usage: `python3 analysis/figures/fig_umap.py <processed.h5ad> <output prefix>` |

### `r_analysis/`: analyses and figures

| File | Purpose |
|---|---|
| `1_`, `2_` | Demultiplexing, clustering, annotation: see `pipeline/01`–`03` |
| `3_analysis.Rmd` | Cohort composition, cell-type filtering, sample correlations |
| `3_differential_expression.Rmd` | Per-cell-type differential expression |
| `4_whippet_gene.Rmd` | TNFAIP3 transcript usage (Whippet) |
| `4_spectra_analysis.ipynb`, `5_spectra*.Rmd/ipynb` | Spectra gene programmes |
| `7_milo.Rmd` | Differential abundance (miloR) |
| `14_analysis.Rmd`, `15_alignment.Rmd`, `17_analysis.Rmd` | Additional analyses (velocity genes, alignment, TF target sets) |
