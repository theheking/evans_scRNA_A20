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

# ---- Paths (set these for your system) ----
: "${PROJECT_DIR:?Set PROJECT_DIR to the project folder (Cell Ranger outputs, files/, out/)}"
: "${SCRATCH_DIR:?Set SCRATCH_DIR to the folder with tools (bin/) and references (reference/)}"
: "${DATA_DIR:?Set DATA_DIR to the folder with large references (reference/)}"



module load java/jdk-17.0.2
module load gcc/13.2.0
module load bcftools
module load samtools
module load htslib

cd ${PROJECT_DIR}/

# FASTA="${SCRATCH_DIR}/reference/GRCh38-GENCODEv44_build/Homo_sapiens.GRCh38.dna.primary_assembly.fa.modified"
# bcftools mpileup -b out/Bam/chr16.filter.bam.lst -f \
#      ${FASTA} \
#      -r chr16 -q 20 -Q 20 --incl-flags 0 --excl-flags 0 | bcftools view \
#      | bcftools filter -e 'REF !~ "^[ATGC]$"'  | \
#      bcftools norm -m-both -f ${FASTA} | grep -v "<X>" | bgzip -c > out/germline/chr16.gl.vcf.gz

# java -Xmx120g -jar ${SCRATCH_DIR}/bin/Monopogen/apps/beagle.27Jul16.86a.jar \
#     gl=out/germline/chr16.gl.vcf.gz ref=${DATA_DIR}/reference/1000genomes/1000G_2504_high_coverage/20201028_3202_phased/CCDG_14151_B01_GRM_WGS_2020-08-05_chr16.filtered.shapeit2-duohmm-phased.vcf.gz \
#     chrom=chr16 out=out/germline/chr16.gp impute=false  modelscale=2  nthreads=24  \
#     gprobs=true  niterations=0
# zless -S out/germline/chr16.gp.vcf.gz   > out/germline/chr16.germline.vcf
# java -Xmx120g -jar ${SCRATCH_DIR}/bin/Monopogen/apps/beagle.27Jul16.86a.jar gt=out/germline/chr16.germline.vcf ref=${DATA_DIR}/reference/1000genomes/1000G_2504_high_coverage/20201028_3202_phased/CCDG_14151_B01_GRM_WGS_2020-08-05_chr16.filtered.shapeit2-duohmm-phased.vcf.gz  chrom=chr16 out=out/germline/chr16.phased impute=false  modelscale=2  nthreads=24  gprobs=true  niterations=0
# rm out/germline/chr16.germline.vcf
FASTA="${DATA_DIR}/reference/GRCh38-GENCODEv44_build/Homo_sapiens.GRCh38.dna.primary_assembly.fa.modified"

# 1) Generate GLs (biallelic SNPs only), normalize/split to biallelic
bcftools mpileup \
  -b out/Bam/chr16.filter.bam.lst \
  -f "${FASTA}" \
  -r chr16 \
  -q 30 -Q 20 \
  -Ou \
| bcftools call -m -V indels -Ou \
| bcftools norm -f "${FASTA}" -m -both -Ou \
| bcftools view -m2 -M2 -v snps \
  -Oz -o out/germline/chr16.gl.vcf.gz

tabix -f -p vcf out/germline/chr16.gl.vcf.gz

# 2) Beagle: phase directly from GLs (keep genotype probabilities), let it iterate
java -Xmx120g -jar ${SCRATCH_DIR}/bin/Monopogen/apps/beagle.27Jul16.86a.jar \
  gl=out/germline/chr16.gl.vcf.gz \
  ref=${DATA_DIR}/reference/1000genomes/1000G_2504_high_coverage/20201028_3202_phased/CCDG_14151_B01_GRM_WGS_2020-08-05_chr16.filtered.shapeit2-duohmm-phased.vcf.gz \
  chrom=chr16 \
  out=out/germline/chr16.phased \
  impute=false gprobs=true modelscale=2 nthreads=24 niterations=10

tabix -f -p vcf out/germline/chr16.phased.vcf.gz
