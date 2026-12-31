#!/bin/bash
#PBS -l storage=<storage>
#PBS -l walltime=48:00:00
#PBS -m be
#PBS -j oe
#PBS -q megamem
#PBS -P <project>
#PBS -l storage=<storage>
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
# module load vcftools

# for vcf in `ls -r ${PROJECT_DIR}/out/germline/*gl*gz`
# do
#     # echo $vcf
#     FILE="${vcf%.gl.vcf.gz}.phased.vcf.gz"
#     #if the phased version of 
#     # echo $FILE
#     if [ -f $FILE ]; then
#         # echo "File $FILE exists."
#         echo ""
#     else
#         # echo "File $FILE does not exist."
#         chrom=`basename --suffix=".gl.vcf.gz" $vcf`
#         echo $chrom
#         run_script="${PROJECT_DIR}/out/Script/runGermline_${chrom}.sh"
#         java -Xmx120g -jar ${SCRATCH_DIR}/bin/Monopogen/apps/beagle.27Jul16.86a.jar gl=out/germline/${chrom}.gl.vcf.gz ref=${DATA_DIR}/reference/1000genomes/1000G_2504_high_coverage/20201028_3202_phased/CCDG_14151_B01_GRM_WGS_2020-08-05_${chrom}.filtered.shapeit2-duohmm-phased.vcf.gz  chrom=${chrom} out=out/germline/${chrom}.gp impute=false  modelscale=2  nthreads=24  gprobs=true  niterations=0
#         zless -S out/germline/${chrom}.gp.vcf.gz   > out/germline/${chrom}.germline.vcf
#         java -Xmx120g -jar ${SCRATCH_DIR}/bin/Monopogen/apps/beagle.27Jul16.86a.jar gt=out/germline/${chrom}.germline.vcf ref=${DATA_DIR}/reference/1000genomes/1000G_2504_high_coverage/20201028_3202_phased/CCDG_14151_B01_GRM_WGS_2020-08-05_${chrom}.filtered.shapeit2-duohmm-phased.vcf.gz  chrom=${chrom} out=out/germline/${chrom}.phased impute=false  modelscale=2  nthreads=24  gprobs=true  niterations=0
#         rm out/germline/${chrom}.germline.vcf
#     fi
# done



# for vcf in `ls -r ${PROJECT_DIR}/out/germline/chr*.phased.vcf.gz`
# do
#     # echo $vcf
#     FILE="${vcf%.phased.vcf.gz}.phased.filtered.vcf"
#     #if the phased version of 
#     # echo $FILE
#     if [ -f $FILE ]; then
#         # echo "File $FILE exists."
#         echo ""
#     else
#         ##filter for the
#         zcat $vcf | awk -F '\t' 'BEGIN {OFS="\t"} \
#         /^#/ || (NR > 1 && $10 ~ /^(1\|1|1\|0|0\|1)$/ && \
#         $11 == "0|0" && \
#         $12 == "0|0" && \
#         $13 == "0|0" && \
#         $14 == "0|0") {print}' | cut -f 1-10 > $FILE
#         bgzip $FILE 
#         tabix -p vcf ${FILE}.gz
#     fi
# done


# #concat all the filtered phased vcf files
# bcftools concat -Oz -o concat.phased.filtered.vcf.gz chr1.phased.filtered.vcf.gz chr10.phased.filtered.vcf.gz \
# chr11.phased.filtered.vcf.gz chr12.phased.filtered.vcf.gz chr13.phased.filtered.vcf.gz chr14.phased.filtered.vcf.gz \
# chr15.phased.filtered.vcf.gz chr16.phased.filtered.vcf.gz chr17.phased.filtered.vcf.gz chr18.phased.filtered.vcf.gz \
# chr19.phased.filtered.vcf.gz chr2.phased.filtered.vcf.gz chr20.phased.filtered.vcf.gz chr21.phased.filtered.vcf.gz \
# chr22.phased.filtered.vcf.gz chr3.phased.filtered.vcf.gz chr4.phased.filtered.vcf.gz chr5.phased.filtered.vcf.gz \
# chr6.phased.filtered.vcf.gz chr7.phased.filtered.vcf.gz chr8.phased.filtered.vcf.gz chr9.phased.filtered.vcf.gz
cd ${PROJECT_DIR}/out/germline/

#tabix -p vcf all phased vcf files 
for vcf in `ls -r ${PROJECT_DIR}/out/germline/*.phased.vcf.gz`
do
    tabix -p vcf $vcf
done

#concat all the filtered phased vcf files
bcftools concat -Oz -o concat.phased.vcf.gz chr1.phased.vcf.gz chr10.phased.vcf.gz \
chr11.phased.vcf.gz chr12.phased.vcf.gz chr13.phased.vcf.gz chr14.phased.vcf.gz \
chr15.phased.vcf.gz chr16.phased.vcf.gz chr17.phased.vcf.gz chr18.phased.vcf.gz \
chr19.phased.vcf.gz chr2.phased.vcf.gz chr20.phased.vcf.gz chr21.phased.vcf.gz \
chr22.phased.vcf.gz chr3.phased.vcf.gz chr4.phased.vcf.gz chr5.phased.vcf.gz \
chr6.phased.vcf.gz chr7.phased.vcf.gz chr8.phased.vcf.gz chr9.phased.vcf.gz

#cd ${PROJECT_DIR}/reference/
#wget https://ftp.ncbi.nih.gov/snp/latest_release/VCF/GCF_000001405.40.gz
#wget https://ftp.ncbi.nih.gov/snp/latest_release/VCF/GCF_000001405.40.gz.tbi
# mv GCF_000001405.40.gz dbsnp_hg38.vcf.gz
# mv GCF_000001405.40.gz.tbi dbsnp_hg38.vcf.gz.tbi    

DBSNP_VCF="${PROJECT_DIR}/out/reference/dbsnp_hg38.vcf.gz"
# === STEP 4: ANNOTATE rsIDs USING dbSNP === #
echo "Annotating rsIDs..."
tabix -p vcf concat.phased.filtered.vcf.gz
bcftools annotate -a ${DBSNP_VCF} -c CHROM,POS,REF,ALT,ID -Oz \
  -o concat.phased.filtered.annotated.vcf.gz concat.phased.filtered.vcf.gz
tabix -p vcf concat.phased.filtered.annotated.vcf.gz

#larger one with concat.phased.vcf.gz
bcftools annotate -a ${DBSNP_VCF} -c ID -Oz \
  -o concat.phased.annotated.vcf.gz concat.phased.vcf.gz

echo "[✓] Pipeline complete. Final output: concat.phased.filtered.annotated.vcf.gz"

#Updates the de novo SNP filtering logic for better robustness
#Adds rsID annotation using dbSNP
#Produces a final, annotated VCF for downstream ClinVar or immune relevance checks

