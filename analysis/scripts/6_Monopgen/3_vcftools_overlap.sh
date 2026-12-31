
# ---- Paths (set these for your system) ----
: "${PROJECT_DIR:?Set PROJECT_DIR to the project folder (Cell Ranger outputs, files/, out/)}"
: "${SCRATCH_DIR:?Set SCRATCH_DIR to the folder with tools (bin/) and references (reference/)}"
: "${DATA_DIR:?Set DATA_DIR to the folder with large references (reference/)}"


module load java


#outputs all the scripts found in 6_Monopgen 
##watch the Monopgen'
###GCST90435806
cd ${DATA_DIR}/reference/immune_snp_gwas_catalog/GCST90435806
awk '{print "chr"$1"\t"$2"\t"$2"\t"$3}' GCST90435806.tsv > GCST90435806.bed
liftOver GCST90435806.bed ${DATA_DIR}/reference/liftOver_chain/hg19ToHg38.over.chain.gz GCST90435806.hg38.bed GCST90435806.hg38.unmapped.bed


bcftools convert --samples GCST90435806 --tsv2vcf GCST90435806.hg38.info.tsv convert -c CHROM,POS,ID,AA --fasta-ref ${REFERENCE} -o GCST90435806.hg38.vcf.gz

#change every / in the output vcf to | 
zcat GCST90435806.hg38.vcf.gz | sed 's/\//|/g' | bgzip -c > GCST90435806.hg38.subbed.vcf.gz
##sort java -jar picard.jar SortVcf 
# java -jar ${SCRATCH_DIR}/bin/picard/build/libs/picard.jar SortVcf \
#     I=GCST90435806.hg38.vcf.subbed.gz O=GCST90435806.hg38.sorted.subbed.vcf.gz


###GCST90018865
# add a column for row number Idiopathic thrombocytopenic purpura
cd ${DATA_DIR}/reference/immune_snp_gwas_catalog/GCST90018865

awk 'BEGIN {OFS="\t"} {print NR, $0}' GCST90018865_buildGRCh37.tsv > GCST90018865_buildGRCh37.rownum.tsv
awk '{print "chr"$2"\t"$3"\t"$3"\t"$1}' GCST90018865_buildGRCh37.rownum.tsv > GCST90018865_buildGRCh37.rownum.bed
liftOver GCST90018865_buildGRCh37.rownum.bed ${DATA_DIR}/reference/liftOver_chain/hg19ToHg38.over.chain.gz GCST90018865_buildGRCh37.hg38.bed GCST90018865_buildGRCh37.hg38.unmapped.bed



####Python script####
5_reformatting_vcf.py 


cd ${PROJECT_DIR}/out/germline/
###GCST90435806
phased_vcf="${PROJECT_DIR}/out/germline/concat.phased.filtered.vcf.gz"
study="${DATA_DIR}/reference/immune_snp_gwas_catalog/GCST90435806/GCST90435806.hg38.subbed.vcf.gz"
study_name="GCST90435806"

# zless ${phased_vcf} | grep -v "0|0" | bgzip -c > ${phased_vcf_het}
vcftools --gzvcf ${phased_vcf} --gzdiff ${study} --diff-site --out ${study_name} --chr chr1,chr2,chr3,chr4,chr5,chr6,chr7,chr8,chr9,chr10,chr11,chr12,chr13,chr14,chr15,chr16,chr17,chr18,chr19,chr20,chr21,chr22
--diff-discordance-matrix

###GCST90018865
phased_vcf="${PROJECT_DIR}/out/germline/concat.phased.filtered.vcf.gz"
phased_vcf_het=`echo ${phased_vcf} | sed 's/.vcf.gz/.het.vcf.gz/'`
study="${DATA_DIR}/reference/immune_snp_gwas_catalog/GCST90018865/GCST90018865_buildGRCh37.hg38.vcf"
study_name="GCST90018865"

# zless ${phased_vcf} | grep -v "0|0" | bgzip -c > ${phased_vcf_het}
vcftools --gzvcf  ${phased_vcf} --diff ${study} --diff-site --out ${study_name}
 --diff-site-discordance --diff-discordance-matrix


 