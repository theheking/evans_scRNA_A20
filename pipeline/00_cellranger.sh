#!/bin/bash
#PBS -q normal
#PBS -l ncpus=12
#PBS -l mem=120GB
#PBS -l jobfs=30GB
#PBS -l walltime=48:00:00
#PBS -l wd
#PBS -j oe
# (Add your own -P project and -l storage lines for your cluster.)
###############################################################################
# Step 00: FASTQ -> per-capture filtered count matrices (Cell Ranger 8.0.0)
#
#   CAP1  proband pre-SCTx         gene expression only (not hashtagged)
#   CAP2  pool 1 (brother, mother) gene expression + HTO-1/HTO-2
#   CAP3  pool 2 (father, proband post-SCTx) gene expression + HTO-3/HTO-4
#
# Reference used for the published figures: custom Ensembl GRCh38 release 77, built below
# (19,863 genes; the lncRNA filter matches no genes in release 77, so this is protein-coding genes).
# FASTQs must be named <capture>_S1_L00N_{I1,I2,R1,R2}_001.fastq.gz and sit in
#   ${FASTQ_DIR}/<capture>/GEX/   and   ${FASTQ_DIR}/<capture>/HTO/
#
# Usage:  FASTQ_DIR=/path/fastqs ENSEMBL_DIR=/path/with/Homo_sapiens.GRCh38.77.gtf+fasta \
#         OUT_DIR=../data/cellranger bash 00_cellranger.sh
# Outputs: ${OUT_DIR}/<capture>/outs/filtered_feature_bc_matrix/ and possorted_genome_bam.bam
###############################################################################
set -euo pipefail
PIPELINE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
: "${FASTQ_DIR:?Set FASTQ_DIR}"
: "${ENSEMBL_DIR:?Set ENSEMBL_DIR to the folder with Homo_sapiens.GRCh38.77.gtf and Homo_sapiens.GRCh38.dna_sm.primary_assembly.fa}"
OUT_DIR="${OUT_DIR:-${PIPELINE_DIR}/../data/cellranger}"
REF_DIR="${REF_DIR:-${ENSEMBL_DIR}/GRCh38_ens77}"
THREADS="${THREADS:-12}"
MEM_GB="${MEM_GB:-110}"
FEATURE_REF="${PIPELINE_DIR}/config/cellranger/feature_ref_HTO.csv"

cellranger --version
mkdir -p "${OUT_DIR}"

# Build the reference once (Ensembl release 77; from ftp.ensembl.org/pub/release-77/)
if [[ ! -d "${REF_DIR}" ]]; then
  cd "${ENSEMBL_DIR}"
  cellranger mkgtf Homo_sapiens.GRCh38.77.gtf Homo_sapiens.filtered.GRCh38.77.gtf \
    --attribute=gene_biotype:protein_coding --attribute=gene_biotype:lncRNA
  grep -E '^(1|2|3|4|5|6|7|8|9|10|11|12|13|14|15|16|17|18|19|20|21|22|MT|X|Y)' \
    Homo_sapiens.filtered.GRCh38.77.gtf > Homo_sapiens.filtered.final.GRCh38.77.gtf
  cellranger mkref --genome="$(basename "${REF_DIR}")" --fasta=Homo_sapiens.GRCh38.dna_sm.primary_assembly.fa \
    --genes=Homo_sapiens.filtered.final.GRCh38.77.gtf
fi
cd "${OUT_DIR}"

for CAP in CAP1 CAP2 CAP3; do
  # Fill the FASTQ path into the library template
  LIB="${OUT_DIR}/libraries_${CAP}.csv"
  sed "s#\${FASTQ_DIR}#${FASTQ_DIR}#g" "${PIPELINE_DIR}/config/cellranger/libraries_${CAP}.csv" > "${LIB}"

  FEATURE_ARGS=()
  if grep -q "Antibody Capture" "${LIB}"; then FEATURE_ARGS=(--feature-ref "${FEATURE_REF}"); fi

  cellranger count --id="${CAP}" \
                   --transcriptome="${REF_DIR}" \
                   --libraries="${LIB}" \
                   ${FEATURE_ARGS[@]+"${FEATURE_ARGS[@]}"} \
                   --include-introns false \
                   --create-bam true \
                   --localcores="${THREADS}" --localmem="${MEM_GB}"
done

# IG/TR gene list used in step 02. resources/ig_tr_genes.txt was made this way from the
# 10x GRCh38-2024-A annotation (GENCODE gene_type attribute); genes are matched by name.
# Optional: set GENCODE_REF_DIR=/path/refdata-gex-GRCh38-2024-A to rebuild it.
if [[ -n "${GENCODE_REF_DIR:-}" ]]; then
  zcat "${GENCODE_REF_DIR}/genes/genes.gtf.gz" | awk -F'\t' '$3 == "gene"' | \
    grep -E 'gene_type "(IG_C_gene|IG_D_gene|IG_J_gene|IG_LV_gene|IG_V_gene|IG_V_pseudogene|IG_J_pseudogene|IG_C_pseudogene|TR_C_gene|TR_D_gene|TR_J_gene|TR_V_gene|TR_V_pseudogene|TR_J_pseudogene)"' | \
    sed -E 's/.*gene_name "([^"]+)".*/\1/' | sort -u > "${OUT_DIR}/ig_tr_genes_from_reference.txt"
  echo "Compare ${OUT_DIR}/ig_tr_genes_from_reference.txt with resources/ig_tr_genes.txt"
fi
echo "Done."
