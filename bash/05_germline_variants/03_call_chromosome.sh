#!/bin/bash
#PBS -q normal
#PBS -P <project>
#PBS -l storage=<storage>
#PBS -l ncpus=5
#PBS -l mem=100GB
#PBS -l jobfs=40GB
#PBS -l walltime=48:00:00
#PBS -m be
#PBS -j oe

# Germline SNP calling and phasing for ONE chromosome (Monopogen/Beagle).
# All 22 autosomes: bash 04_submit_all_chromosomes.sh

# ---- Paths (set these for your system) ----
: "${PROJECT_DIR:?Set PROJECT_DIR to the project folder (Cell Ranger outputs, files/, out/)}"
: "${SCRATCH_DIR:?Set SCRATCH_DIR to the folder with tools (bin/) and references (reference/)}"
: "${DATA_DIR:?Set DATA_DIR to the folder with large references (reference/)}"

# Chromosome: 1-22, from the first argument or from qsub -v CHR=...
CHR="${1:-${CHR:-}}"
[[ "${CHR}" =~ ^([1-9]|1[0-9]|2[0-2])$ ]] || { echo "Usage: $0 <chromosome 1-22>   (or qsub -v CHR=<1-22> $0)" >&2; exit 2; }
CHROM="chr${CHR}"

module load java/jdk-17.0.2
module load gcc/13.2.0
module load bcftools
module load samtools
module load htslib

cd ${PROJECT_DIR}/

FASTA="${DATA_DIR}/reference/GRCh38-GENCODEv44_build/Homo_sapiens.GRCh38.dna.primary_assembly.fa.modified"

# 1) Generate GLs (biallelic SNPs only), normalize/split to biallelic
bcftools mpileup \
  -b out/Bam/${CHROM}.filter.bam.lst \
  -f "${FASTA}" \
  -r "${CHROM}" \
  -q 30 -Q 20 \
  -Ou \
| bcftools call -m -V indels -Ou \
| bcftools norm -f "${FASTA}" -m -both -Ou \
| bcftools view -m2 -M2 -v snps \
  -Oz -o out/germline/${CHROM}.gl.vcf.gz

tabix -f -p vcf out/germline/${CHROM}.gl.vcf.gz

# 2) Beagle: phase directly from GLs (keep genotype probabilities), let it iterate
java -Xmx120g -jar ${SCRATCH_DIR}/bin/Monopogen/apps/beagle.27Jul16.86a.jar \
  gl=out/germline/${CHROM}.gl.vcf.gz \
  ref=${DATA_DIR}/reference/1000genomes/1000G_2504_high_coverage/20201028_3202_phased/CCDG_14151_B01_GRM_WGS_2020-08-05_${CHROM}.filtered.shapeit2-duohmm-phased.vcf.gz \
  chrom=${CHROM} \
  out=out/germline/${CHROM}.phased \
  impute=false gprobs=true modelscale=2 nthreads=24 niterations=10

tabix -f -p vcf out/germline/${CHROM}.phased.vcf.gz
