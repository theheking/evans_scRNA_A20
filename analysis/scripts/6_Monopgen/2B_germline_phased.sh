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

REFERENCE_FASTA="${DATA_DIR}/reference/GRCh38-GENCODEv44_build/Homo_sapiens.GRCh38.dna.primary_assembly.fa.modified"
DBSNP_VCF="${DATA_DIR}/reference/dbsnp_hg38.vcf.gz"

# # === STEP 1: BEAGLE PHASING LOOP === #
# for vcf in ${PROJECT_DIR}/out/germline/*gl*gz; do
#     FILE="${vcf%.gl.vcf.gz}.phased.vcf.gz"
#     if [ ! -f $FILE ]; then
#         chrom=$(basename --suffix=".gl.vcf.gz" $vcf)
#         echo "Phasing chromosome: $chrom"
#         java -Xmx120g -jar ${SCRATCH_DIR}/bin/Monopogen/apps/beagle.27Jul16.86a.jar \
#             gl=out/germline/${chrom}.gl.vcf.gz \
#             ref=${DATA_DIR}/reference/1000genomes/1000G_2504_high_coverage/20201028_3202_phased/CCDG_14151_B01_GRM_WGS_2020-08-05_${chrom}.filtered.shapeit2-duohmm-phased.vcf.gz \
#             chrom=${chrom} out=out/germline/${chrom}.gp impute=false modelscale=2 nthreads=24 gprobs=true niterations=0
#         zless -S out/germline/${chrom}.gp.vcf.gz > out/germline/${chrom}.germline.vcf
#         java -Xmx120g -jar ${SCRATCH_DIR}/bin/Monopogen/apps/beagle.27Jul16.86a.jar \
#             gt=out/germline/${chrom}.germline.vcf \
#             ref=${DATA_DIR}/reference/1000genomes/1000G_2504_high_coverage/20201028_3202_phased/CCDG_14151_B01_GRM_WGS_2020-08-05_${chrom}.filtered.shapeit2-duohmm-phased.vcf.gz \
#             chrom=${chrom} out=out/germline/${chrom}.phased impute=false modelscale=2 nthreads=24 gprobs=true niterations=0
#         rm out/germline/${chrom}.germline.vcf
#     fi
# done


# === STEP 2: DE NOVO SNP FILTERING === #
OUT_FOLDER="${PROJECT_DIR}/out/germline_strict/"
mkdir -p ${OUT_FOLDER}
cd ${OUT_FOLDER}

for vcf in ${PROJECT_DIR}/out/germline/chr*.phased.vcf.gz; do
    #change the location of base
    OUT=`basename $OUT`
    OUT="${OUT_FOLDER}${vcf%.phased.vcf.gz}.phased.filtered.vcf"
    if [ ! -f "$OUT.gz" ]; then
        echo "Filtering de novo SNPs in: $vcf"
        echo $OUT
        zcat $vcf | awk -F '\t' 'BEGIN {OFS="\t"} \
        /^#/ {print} \
        !/^#/ && $10 ~ /^(1[|/]1|1[|/]0|0[|/]1)$/ && \
                  $11 ~ /^(0[|/]0|\.\/\.|\.\|\.|\.|\.)$/ && \
                  $12 ~ /^(0[|/]0|\.\/\.|\.\|\.|\.|\.)$/ && \
                  $13 ~ /^(0[|/]0|\.\/\.|\.\|\.|\.|\.)$/ && \
                  $14 ~ /^(0[|/]0|\.\/\.|\.\|\.|\.|\.)$/ {print}' \
        | cut -f1-10 > $OUT
        bgzip -c $OUT > ${OUT}.gz
        tabix -p vcf ${OUT}.gz
        rm $OUT
    fi
done

# === STEP 3: CONCATENATE DE NOVO FILTERED FILES === #
echo "Concatenating all filtered VCFs..."
bcftools concat -Oz -o concat.phased.filtered.vcf.gz \
    chr1.phased.filtered.vcf.gz chr2.phased.filtered.vcf.gz chr3.phased.filtered.vcf.gz \
    chr4.phased.filtered.vcf.gz chr5.phased.filtered.vcf.gz chr6.phased.filtered.vcf.gz \
    chr7.phased.filtered.vcf.gz chr8.phased.filtered.vcf.gz chr9.phased.filtered.vcf.gz \
    chr10.phased.filtered.vcf.gz chr11.phased.filtered.vcf.gz chr12.phased.filtered.vcf.gz \
    chr13.phased.filtered.vcf.gz chr14.phased.filtered.vcf.gz chr15.phased.filtered.vcf.gz \
    chr16.phased.filtered.vcf.gz chr17.phased.filtered.vcf.gz chr18.phased.filtered.vcf.gz \
    chr19.phased.filtered.vcf.gz chr20.phased.filtered.vcf.gz chr21.phased.filtered.vcf.gz \
    chr22.phased.filtered.vcf.gz
tabix -p vcf concat.phased.filtered.vcf.gz

# === STEP 4: ANNOTATE rsIDs USING dbSNP === #
echo "Annotating rsIDs..."
bcftools annotate -a ${DBSNP_VCF} -c ID -Oz \
  -o concat.phased.filtered.annotated.vcf.gz concat.phased.filtered.vcf.gz
tabix -p vcf concat.phased.filtered.annotated.vcf.gz

echo "[✓] Pipeline complete. Final output: concat.phased.filtered.annotated.vcf.gz"