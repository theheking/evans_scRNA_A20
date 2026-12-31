
***Under construction***

# Immune Dysregulation Associated with a Non-coding TNFAIP3 Splice-site Variant in Paediatric Evans Syndrome

# Abstract
## Background
Evans syndrome is a rare, severe autoimmune disorder associated with immune dysregulation, but its genetic and molecular mechanisms remain poorly understood. Although *TNFAIP3* variants are linked to autoimmunity, the contribution of non-coding variants remains unclear.

## Objective
To investigate the genetic and immunological effects of a previously uncharacterised *TNFAIP3* splice acceptor variant (c.-15-2A>G) in a child with severe Evans syndrome.

## Methods
Family-based genomic and immunological analyses were performed in a 4-year-old patient and relatives. Sanger sequencing, bioinformatic modelling and minigene assays assessed variant function. Family-matched single-cell RNA sequencing and flow cytometry characterised immune cell composition and function.

## Results
The variant was identified in the proband, her mother and brother, although only the proband developed severe, treatment-refractory Evans syndrome. Minigene assays demonstrated low-level exon 2 skipping, while variant carrier cells showed alternative donor usage and reduced *TNFAIP3* expression, specifically in the proband. Single-cell analysis revealed altered immune cell populations, an interferon-dominated transcriptional state, reduced tumour necrosis factor-nuclear factor-κB programme activity in monocytes and an activated, cytotoxic CD8⁺ T-cell profile. Flow cytometry confirmed increased basal CD4⁺ T-cell activation markers.

## Conclusion
These findings link a non-coding *TNFAIP3* variant to immune dysregulation in paediatric Evans syndrome, highlighting that disease may involve lineage-specific immune alterations rather than uniform nuclear factor-κB hyperactivation.

# Links
Please access the website: 

- https://evans-scrna-a20.readthedocs.io/en/latest/

# Code

There are two routes from the count matrices to the figures. **`analysis/` is the primary route**: it is the
code that made the published figures, de-identified but otherwise unchanged.

| Route | Folder | Use it to |
|---|---|---|
| **Primary: figure code** | [`analysis/`](analysis/README.md) | reproduce the published panels exactly |
| Portable re-implementation | [`pipeline/`](pipeline/README.md) | rebuild the processed matrix from FASTQ in one run |

**How the two connect.** The published UMAP and cell-type labels come from `analysis/r_analysis/2_clustering.Rmd`.
That notebook loads two cached objects made in January 2025: the Harmony-integrated object
(`pbmc10k_test_harmony.rds`) and the SingleR predictions (`pred.rds`). UMAP and Harmony are not bit-for-bit
reproducible across package versions and thread counts, so recomputing them gives a UMAP with the same
clusters but a different layout. `pipeline/` therefore does QC and integration itself, then, with
`use_published_umap: true` in `config.yml`, replaces its computed UMAP with the published coordinates and keeps
its own as `umap.computed`. It stops if the two cell sets differ. Both routes end at the same 69,541 cells and
labels in `TNFAIP3_ES_scRNA_processed.h5ad`.

Shared colours for family member, carrier status, cell type and pathway are in `analysis/R/palettes.R` and
`analysis/figures/palettes.py`. Every script that colours by these values reads them from there.

```
analysis/
  r_analysis/                 R notebooks that made the figures (numbered in analysis order)
  scripts/                    HPC scripts (Cell Ranger, velocyto, Whippet, Monopogen, Spectra)
  figures/                    figure helpers and palettes.py
  R/palettes.R                shared colour palettes
pipeline/
  00_cellranger.sh            FASTQ -> per-capture count matrices (Cell Ranger 8.0.0, Ensembl GRCh38 r77)
  00b_velocyto.sh             BAM -> spliced/unspliced loom files
  01_demultiplexing.Rmd       HTO demultiplexing, de-identified sample IDs
  02_clustering.Rmd           QC, Harmony integration, clustering, SingleR, published UMAP
  03_celltype_confirmation.Rmd  ScType
  04_export_processed.Rmd     processed .h5ad + analysis object
  05_velocity.ipynb           scVelo RNA velocity
  config.yml                  paths and parameters
tools/check_identifiers.sh    checks the repository against a private identifier list
```

# Data availability

Processed count matrices (per capture), the processed `.h5ad` and the RNA-velocity `.h5ad` are deposited at
ArrayExpress (accession: E-MTAB-XXXXX). Samples are labelled only with de-identified IDs.
The raw dataset includes sensitive genetic information and, in accordance with ethical and privacy guidelines, is not available for public download.

# Citation

The code is archived on Zenodo (DOI: 10.5281/zenodo.XXXXXXX). See [`CITATION.cff`](CITATION.cff).


