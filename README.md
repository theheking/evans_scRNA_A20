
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

| Folder | What is in it |
|---|---|
| [`analysis/`](analysis/README.md) | R Markdown notebooks in numbered parts that follow the paper; these made the published figures |
| [`bash/`](bash/README.md) | Cluster scripts, in the order they run |
| [`pipeline/`](pipeline/README.md) | Portable rebuild of the processed matrix from FASTQ in one run |
| `reports/` | Knitted notebooks (HTML); the website pages are built from these |
| `source/`, `tools/` | Website source; report rendering and identifier check |

```
analysis/
  01_cells/                     demultiplexing, clustering, cell types, composition
  02_tnfaip3/                   transcripts, expression, splicing, allele-specific expression
  03_differential_expression/   proband, carriers and non-carriers; transcription-factor targets
  04_spectra/                   gene programmes
  05_velocity/                  RNA velocity
  06_not_in_paper/              exploratory
  shared/                       colour palettes, UMAP panels
bash/
  01_cellranger/  02_velocyto/  03_pseudobulk/  04_whippet/
  05_germline_variants/  06_allele_specific/  07_not_in_paper/
```

[`analysis/README.md`](analysis/README.md) lists which notebook makes each figure.

**How `analysis/` and `pipeline/` connect.** The published UMAP and cell-type labels come from
`analysis/01_cells/02_clustering.Rmd`, which loads two cached objects made in January 2025: the Harmony-integrated
object (`pbmc10k_test_harmony.rds`) and the SingleR predictions (`pred.rds`). UMAP and Harmony are not bit-for-bit
reproducible across package versions, so `pipeline/` does its own QC and integration, then uses the published UMAP
coordinates (`use_published_umap: true` in `config.yml`). Both end at the same 69,541 cells in
`TNFAIP3_ES_scRNA_processed.h5ad`.

# Data availability

Processed count matrices (per capture), the processed `.h5ad` and the RNA-velocity `.h5ad` are deposited at
ArrayExpress (accession: E-MTAB-XXXXX). Samples are labelled only with de-identified IDs.
The raw dataset includes sensitive genetic information and, in accordance with ethical and privacy guidelines, is not available for public download.

# Citation

The code is archived on Zenodo (DOI: 10.5281/zenodo.XXXXXXX). See [`CITATION.cff`](CITATION.cff).


