#!/bin/bash
#PBS -q normal
#PBS -l ncpus=12
#PBS -l mem=120GB
#PBS -l jobfs=30GB
#PBS -l walltime=24:00:00
#PBS -l wd
#PBS -j oe
###############################################################################
# Step 00b: spliced/unspliced counts with velocyto for each capture.
# Needs the Cell Ranger outputs from 00_cellranger.sh (BAM + filtered barcodes).
#
# For the published figures the looms were made from Cell Ranger 8.0.0 BAMs aligned to 10x GRCh38-2024-A,
# counted with the Ensembl release 77 GTF (Homo_sapiens.filtered.final.GRCh38.77.gtf).
#
# Usage:  GTF=/path/annotation.gtf RMSK_GTF=/path/hg38_rmsk.gtf \
#         CELLRANGER_DIR=../data/cellranger OUT_DIR=../data/velocyto bash 00b_velocyto.sh
# Output: ${OUT_DIR}/CAP1.loom, CAP2.loom, CAP3.loom
###############################################################################
set -euo pipefail
PIPELINE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
: "${GTF:?Set GTF to the gene annotation to count against}"
CELLRANGER_DIR="${CELLRANGER_DIR:-${PIPELINE_DIR}/../data/cellranger}"
OUT_DIR="${OUT_DIR:-${PIPELINE_DIR}/../data/velocyto}"
THREADS="${THREADS:-12}"
RMSK_GTF="${RMSK_GTF:-}"            # optional UCSC RepeatMasker GTF (same chr naming as the reference)
mkdir -p "${OUT_DIR}"

if [[ "${GTF}" == *.gz ]]; then zcat "${GTF}" > "${OUT_DIR}/genes.gtf"; GTF="${OUT_DIR}/genes.gtf"; fi

MASK_ARGS=()
if [[ -n "${RMSK_GTF}" ]]; then MASK_ARGS=(-m "${RMSK_GTF}"); else echo "[WARN] No RMSK_GTF: running without a repeat mask"; fi

for CAP in CAP1 CAP2 CAP3; do
  SAMPLE_DIR="${CELLRANGER_DIR}/${CAP}"
  [[ -f "${SAMPLE_DIR}/outs/possorted_genome_bam.bam" ]] || { echo "[ERROR] BAM missing for ${CAP}" >&2; exit 1; }
  echo "Processing ${CAP} $(date)"
  velocyto run10x --verbose --samtools-threads "${THREADS}" ${MASK_ARGS[@]+"${MASK_ARGS[@]}"} "${SAMPLE_DIR}" "${GTF}"
  mv "${SAMPLE_DIR}/velocyto/${CAP}.loom" "${OUT_DIR}/${CAP}.loom"
done
echo "Finished $(date)"
