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

# Add dbSNP rsIDs to the merged calls and to the proband-only calls (from 06_filter_proband_only.sh)
cd ${PROJECT_DIR}/out/germline/
DBSNP_VCF="${PROJECT_DIR}/out/reference/dbsnp_hg38.vcf.gz"   # NCBI dbSNP GCF_000001405.40, renamed

tabix -f -p vcf concat.phased.filtered.vcf.gz
bcftools annotate -a ${DBSNP_VCF} -c CHROM,POS,REF,ALT,ID -Oz \
  -o concat.phased.filtered.annotated.vcf.gz concat.phased.filtered.vcf.gz
tabix -f -p vcf concat.phased.filtered.annotated.vcf.gz

bcftools annotate -a ${DBSNP_VCF} -c ID -Oz \
  -o concat.phased.annotated.vcf.gz concat.phased.vcf.gz
