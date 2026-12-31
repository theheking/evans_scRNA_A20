# Cluster scripts

PBS scripts for the steps that run on a cluster, in order. Copy `config.example.sh` to `config.sh`, set the paths, and
`source bash/config.sh`. Replace `<project>` and `<storage>` in the `#PBS` lines. Every script stops if a path is missing.

| Step | Script | What it does |
|---|---|---|
| **01 Cell Ranger** | `01_count_all_captures.sh`, `02_count_each_capture.sh` | FASTQ to count matrices and BAMs |
| **02 velocyto** | `01_velocyto.sh` | BAMs to spliced/unspliced loom files |
| **03 Pseudobulk** | `01_merge_bams.sh` | Merge and deduplicate the capture BAMs |
| | `02_split_by_sample_and_celltype.sh` | One BAM per sample and cell type |
| | `03_extract_tnfaip3_locus.sh` | *TNFAIP3* region of each BAM |
| **04 Whippet** | `01_quantify_refseq.sh`, `02_quantify_ensembl.sh` | Expression and PSI, RefSeq or Ensembl annotation |
| | `03_delta_psi.sh` | Differential splicing |
| **05 Germline variants** | `01_download_1000genomes.sh`, `02_prepare_monopogen.sh` | Reference panel, Monopogen set-up |
| | `03_call_chromosome.sh` | Call and phase **one** chromosome (argument: 1–22) |
| | `04_submit_all_chromosomes.sh` | Submit step 03 for chromosomes 1–22 |
| | `05_merge_chromosomes.sh` | Merge the 22 VCFs |
| | `06_filter_proband_only.sh` | Variants only in the proband; adds the *TNFAIP3* variant as a site |
| | `07_annotate_rsids.sh`, `08_gwas_overlap.sh` | dbSNP IDs, overlap with GWAS variants |
| **06 Allele-specific** | `01_ase_read_counter.sh` | GATK ASEReadCounter at those sites (Fig E6A) |

`07_not_in_paper/` holds a script that no figure uses. [`pipeline/`](../pipeline/README.md) has portable versions of
steps 01 and 02.
