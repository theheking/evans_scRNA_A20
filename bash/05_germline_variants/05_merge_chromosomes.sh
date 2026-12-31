#!/bin/bash
#PBS -l storage=<storage>
#PBS -l walltime=48:00:00
#PBS -m be
#PBS -j oe
#PBS -q megamem
#PBS -P <project>
#PBS -l ncpus=1
#PBS -l mem=1200GB

# ---- Paths (set these for your system) ----
: "${PROJECT_DIR:?Set PROJECT_DIR to the project folder (Cell Ranger outputs, files/, out/)}"
: "${SCRATCH_DIR:?Set SCRATCH_DIR to the folder with tools (bin/) and references (reference/)}"
: "${DATA_DIR:?Set DATA_DIR to the folder with large references (reference/)}"


cd ${PROJECT_DIR}/
module load samtools
module load bcftools
module load htslib

# Merge the phased calls of all autosomes into one VCF
cd ${PROJECT_DIR}/out/germline/
PHASED=(chr{1..22}.phased.vcf.gz)

for vcf in "${PHASED[@]}"; do tabix -f -p vcf "$vcf"; done
bcftools concat -Oz -o concat.phased.vcf.gz "${PHASED[@]}"
