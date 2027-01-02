# Analysis notebooks

R Markdown notebooks in numbered parts that follow the paper. Run them in order: part, then notebook number.
Velocity and the Spectra model fit are Python notebooks. They need the cluster outputs from [`bash/`](../bash/README.md).

| Part | Notebook | What it does | Figures and tables |
|---|---|---|---|
| **1. Cells** | `01_cells/01_demultiplexing.Rmd` | HTO demultiplexing | E1A–B |
| | `01_cells/02_clustering.Rmd` | Quality control, integration, clustering, SingleR, UMAP | 2A, E1C–E, E2A–B, E2E |
| | `01_cells/03_celltype_annotation.Rmd` | ScType fine cell types | E2D |
| | `01_cells/04_composition_and_correlation.Rmd` | Composition, sample correlation | 4A, E2D |
| **2. *TNFAIP3*** | `02_tnfaip3/01_transcript_structure.Rmd` | Transcripts and conservation at the variant | 3B |
| | `02_tnfaip3/02_expression_and_splicing.Rmd` | Expression, isoforms and splicing (Whippet) | 2C, 3C, 3H, E2C, E6B, Table E14 |
| | `02_tnfaip3/03_variants_and_allele_specific_expression.Rmd` | Allele-specific expression, variant annotation | E6A |
| **3. Differential expression** | `03_differential_expression/01_differential_expression.Rmd` | Proband vs each other sample | 4E, E8A–C, Tables E22–E23 |
| | `03_differential_expression/02_carrier_and_proband_vs_noncarrier.Rmd` | Carriers and proband vs non-carriers | 2B, 4B–D, E7B–C |
| | `03_differential_expression/03_tf_target_enrichment.Rmd` | Transcription-factor targets | 4D |
| **4. Spectra** | `04_spectra/01_fit_spectra.ipynb` | Fits the Spectra model | |
| | `04_spectra/02_inspect_spectra.ipynb` | Extracts programme scores | |
| | `04_spectra/03_spectra_programmes.Rmd` | Programme activity by group | 5A–E |
| **5. Velocity** | `05_velocity/01_rna_velocity.ipynb` | scVelo latent time | E7A |

`06_not_in_paper/` holds exploratory notebooks that no figure or table uses. `shared/` holds the colour palettes for R
and Python, used by every notebook, and `fig_umap.py`, which redraws the Fig 2A panels from the processed matrix.

This is the original analysis code, with participant codes replaced by de-identified sample IDs (`P1_preSCTx`,
`P1_postSCTx`, `MOTHER`, `BROTHER`, `FATHER`; captures `CAP1`–`CAP3`), personal paths replaced by settings, and outputs
removed. `01_cells/02_clustering.Rmd` loads the cached Harmony object and SingleR predictions, then uses the published UMAP
coordinates (`shared/published_umap.R`), because UMAP layouts are not reproducible across package versions.

## Inputs

Paths are relative to the repository root; set `EVANS_PROJECT_DIR` to use another folder. Inputs go in `files/` and
outputs in `results/`; git ignores both.

| Object | Made by |
|---|---|
| `results/objects/03_pbmc_celltype_sctype.rds` | `01_cells/03_celltype_annotation.Rmd` (or `pipeline/03`) |
| `results/objects/04_pbmc_celltype_analysis.rds` | `01_cells/04_composition_and_correlation.Rmd` (or `pipeline/04`) |
| `files/cell_metadata.tsv.gz` | ArrayExpress |
| `files/published_umap.tsv.gz` (Fig 2A coordinates) | `tools/export_published_umap.py`, from the ArrayExpress processed matrix |

## Rendered reports

`Rscript tools/render_reports.R` knits parts 1–5 into `reports/`, or name notebooks to knit only those. Run
`bash tools/check_identifiers.sh` before committing reports; it must say PASS.
`02_tnfaip3/03_variants_and_allele_specific_expression.Rmd` is not knitted for the site because it prints individual
germline variant calls.
