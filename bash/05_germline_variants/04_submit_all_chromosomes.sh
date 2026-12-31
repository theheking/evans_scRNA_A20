#!/bin/bash
# Submit 03_call_chromosome.sh once per autosome (chr1-chr22).
# Usage: bash 04_submit_all_chromosomes.sh           all 22
#        bash 04_submit_all_chromosomes.sh 6 16      only these

: "${PROJECT_DIR:?Set PROJECT_DIR (see bash/config.example.sh)}"
: "${SCRATCH_DIR:?Set SCRATCH_DIR (see bash/config.example.sh)}"
: "${DATA_DIR:?Set DATA_DIR (see bash/config.example.sh)}"
export PROJECT_DIR SCRATCH_DIR DATA_DIR

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CHROMOSOMES=("$@"); [[ ${#CHROMOSOMES[@]} -gt 0 ]] || CHROMOSOMES=({1..22})
for CHR in "${CHROMOSOMES[@]}"; do
  qsub -N "germline_chr${CHR}" -v "PROJECT_DIR,SCRATCH_DIR,DATA_DIR,CHR=${CHR}" "${HERE}/03_call_chromosome.sh"
done
