#!/bin/bash

# ---- Paths (set these for your system) ----
: "${PROJECT_DIR:?Set PROJECT_DIR to the project folder (Cell Ranger outputs, files/, out/)}"
: "${SCRATCH_DIR:?Set SCRATCH_DIR to the folder with tools (bin/) and references (reference/)}"
: "${DATA_DIR:?Set DATA_DIR to the folder with large references (reference/)}"
: "${SHARED_DATA_DIR:?Set SHARED_DATA_DIR to the folder with the Whippet genome index (genomes/)}"


#PBS -q normal
#PBS -P <project>
#PBS -l storage=<storage>
#PBS -l ncpus=2
#PBS -l mem=20GB
#PBS -l jobfs=10GB
#PBS -l walltime=48:00:00


module load java
whippet_loc="${PROJECT_DIR}/files/pseudobulk_whippet/"
fastq_loc="${PROJECT_DIR}/files/pseudobulk_fastq/"
OUT_LOC="${PROJECT_DIR}/files/pseudobulk_bam/"
#reverse
picard_path="${SCRATCH_DIR}/bin/picard/build/libs/picard.jar"
WHIPPET_QUANT="${SCRATCH_DIR}/bin/Whippet.jl/bin/whippet-quant.jl"
WHIPPET_IND="${SCRATCH_DIR}/bin/Whippet.jl/bin/whippet-index.jl"

FASTA="${DATA_DIR}/reference/hg38_RefSeq/hg38.fa.gz"
GTF="${DATA_DIR}/reference/hg38_RefSeq/hg38.ncbiRefSeq.gtf.gz"
#WHIPPET_INDEX_LOC="${SHARED_DATA_DIR}/genomes/Hsa38/Homo_sapiens.GRCh38.102_whippet.jls"
WHIPPET_INDEX_LOC="${DATA_DIR}/reference/hg38_RefSeq/Homo_sapiens.GRCh38.whippet.jls"
samtools faidx ${FASTA}


mkdir -p ${whippet_loc} ${fastq_loc}
${SCRATCH_DIR}/bin/julia-1.6.7/bin/julia ${WHIPPET_IND} --suppress-low-tsl --fasta ${FASTA} --gtf ${GTF} -x ${WHIPPET_INDEX_LOC%.jls}

for i in `ls -r ${OUT_LOC}*.bam`
do
    SAMPLE=$(basename $i .bam)
    whippet_loc_final="${whippet_loc}${SAMPLE%.bam*}"
    gene_file="$whippet_loc_final.gene.tpm.gz"
    FASTQ="${fastq_loc}${SAMPLE%.bam*}.fastq.gz"
    echo $gene_file $FASTQ $whippet_loc_final
    if [ ! -f ${gene_file} ]; then
        echo "${SCRATCH_DIR}/bin/julia-1.6.7/bin/julia ${WHIPPET_QUANT} --biascorrect -x ${WHIPPET_INDEX_LOC} -o ${whippet_loc_final} ${i}"
        echo "java -jar ${picard_path} SamToFastq -I $i -F $FASTQ"
        java -jar ${picard_path} SamToFastq -I $i -F $FASTQ
        ${SCRATCH_DIR}/bin/julia-1.6.7/bin/julia ${WHIPPET_QUANT} --biascorrect -x ${WHIPPET_INDEX_LOC} -o ${whippet_loc_final} ${FASTQ}
    else
        echo "whippet ${whippet_loc_final} exists"
    fi
done

 
#test out the ORFannotate 
cd ${PROJECT_DIR}/ORFannotate/
GENOME="${DATA_DIR}/reference/hg38_RefSeq/hg38.fa"
ALTGENOME="${PROJECT_DIR}/ORFannotate/tnfaip3/hg38_RefSeq_SNP.fa"
module load bcftools
VCF="${PROJECT_DIR}/ORFannotate/tnfaip3/snp.vcf"
bgzip -c ${VCF} > ${VCF}.gz
tabix -p vcf ${VCF}.gz
bcftools consensus -f ${GENOME} ${VCF}.gz > ${ALTGENOME}

conda activate ORFannotate
python ORFannotate.py --gtf ./tnfaip3/tnfaip3.gencode.gtf --fa ${GENOME} --outdir output_gencode/ --species human
python ORFannotate.py --gtf ./tnfaip3/tnfaip3.gencode.gtf --fa ${ALTGENOME} --outdir output_gencode_alt/ --species human




#need to compare CD4+ between 
#julia bin/whippet-delta.jl -a sample1-r1.psi.gz,sample1-r2.psi.gz -b sample2-r1.psi.gz,sample2-r2.psi.gz
#../pseudobulk_whippet_old/FATHER_CD8+_T_cells.sortedByCoord.out.psi.gz  ../pseudobulk_whippet_old/P1_postSCTx_CD8+_T_cells.sortedByCoord.out.psi.gz
# ../pseudobulk_whippet_old/BROTHER_CD8+_T_cells.sortedByCoord.out.psi.gz  ../pseudobulk_whippet_old/P1_preSCTx_CD8+_T_cells.sortedByCoord.out.psi.gz
#compare between CD4+ P1_postSCTx_CD8+_T_cells.sortedByCoord.out.psi.gz and all others
whippet_loc="${PROJECT_DIR}/files/pseudobulk_whippet_old/"
${SCRATCH_DIR}/bin/julia-1.6.7/bin/julia ${SCRATCH_DIR}/bin/Whippet.jl/bin/whippet-delta.jl -a ${whippet_loc}/P1_preSCTx_CD4+_T_cells.sortedByCoord.out.psi.gz, -b ${whippet_loc}/FATHER_CD4+_T_cells.sortedByCoord.out.psi.gz,${whippet_loc}/BROTHER_CD4+_T_cells.sortedByCoord.out.psi.gz,${whippet_loc}/P1_postSCTx_CD4+_T_cells.sortedByCoord.out.psi.gz
${SCRATCH_DIR}/bin/julia-1.6.7/bin/julia ${SCRATCH_DIR}/bin/Whippet.jl/bin/whippet-delta.jl -a P1_preSCTx_CD4+_T_cells.sortedByCoord.out.psi.gz, -b P1_postSCTx_CD4+_T_cells.sortedByCoord.out.psi.gz,MOTHER_CD8+_T_cells.sortedByCoord.out.psi.gz


BAM="${PROJECT_DIR}/files/pseudobulk_bam/P1_preSCTx_CD8+_T_cells.sortedByCoord.out.bam"
#unzip .gz and keep the original file
# gunzip -k ${DATA_DIR}/reference/hg38_RefSeq/hg38.fa.gz 
# printf "##fileformat=VCFv4.2\n#CHROM\tPOS\tID\tREF\tALT\tQUAL\tFILTER\tINFO\tFORMAT\tSAMPLE\nchr6\t137871211\t.\tA\tG\t.\t.\t.\tGT\t0/1\n" > snp.vcf
# SNP="${PROJECT_DIR}/files/pseudobulk_bam/snp.vcf.gz"
# bgzip -c snp.vcf > snp.vcf.gz
# tabix -p vcf snp.vcf.gz

# printf "##fileformat=VCFv4.2\n#CHROM\tPOS\tID\tREF\tALT\tQUAL\tFILTER\tINFO\tFORMAT\tSAMPLE\n\
# chr6\t137871211\t.\tA\tG\t.\t.\t.\tGT\t0/1\n\
# chr6\t137871509\trs142122102;COSV52802487\tG\tA\t.\t.\t.\tGT\t0/1\n\
# chr6\t137875014\trs140424499;COSV52797098;COSV52797215\tG\tA\t.\t.\t.\tGT\t0/1\n\
# chr6\t137876194\trs661561;COSV52801907\tA\tC\t.\t.\t.\tGT\t0/1\n\
# chr6\t137878280\trs610604\tG\tT\t.\t.\t.\tGT\t0/1\n\
# chr6\t137881100\trs145731932\tG\tA\t.\t.\t.\tGT\t0/1\n\
# chr6\t137881200\trs138068339;COSV52796997\tC\tT\t.\t.\t.\tGT\t0/1\n" > snp.vcf
# SNP="${PROJECT_DIR}/files/pseudobulk_bam/snp.vcf.gz"

# bgzip -c snp.vcf > snp.vcf.gz
# 


SNP="${PROJECT_DIR}/out/germline/concat.phased.filtered.plus1.vcf.gz"
SNP_INT="${SNP%.vcf.gz}.intervals.list"
tabix -f -p vcf "$SNP"
bcftools query -f '%CHROM:%POS-%POS\n' "$SNP" > "$SNP_INT"
#add chr6\t137871211\t.\tA\tG\t.\t.\t.\tGT\t0/1\n\ to the concat.phased.filtered.vcf.gz
#add chr6:137871211-137881200 to $SNP
# 
CHR=chr6
POS=137871211
# POS2=137871211
POS2=137881200
OUT_LOC="${PROJECT_DIR}/files/pseudobulk_bam/"
FASTA="${DATA_DIR}/reference/hg38_RefSeq/hg38.fa"


FASTA_DICT="${DATA_DIR}/reference/hg38_RefSeq/hg38.dict"

#repeat for every BAM file in ${PROJECT_DIR}/files/pseudobulk_bam
# Reorder BAM to match the FASTA dictionary
#select every bam file eithout reordered.bam at the end
for BAM in `ls ${OUT_LOC}*.bam | grep -v "reordered.bam$"`; do
  if [ ! -f "${BAM%.bam}.reordered.bam" ]; then
    echo "Reordering ${BAM}"
    # Use Picard to reorder the BAM file
    java -jar -Xms16g -Xmx16g ${SCRATCH_DIR}/bin/picard/build/libs/picard.jar ReorderSam \
      I="${BAM}" \
      O="${BAM%.bam}.reordered.bam" \
      R="${FASTA}" \
      SEQUENCE_DICTIONARY="${FASTA_DICT}" \
      CREATE_INDEX=true \
      ALLOW_INCOMPLETE_DICT_CONCORDANCE=true
  else
    echo "Reordered BAM already exists: ${BAM%.bam}.reordered.bam"
  fi
done
 

# Run ASEReadCounter for each BAM file
for BAM in ${OUT_LOC}*reordered.bam; do
    echo "Processing BAM: ${BAM}"
    if [ ! -f "${BAM%.reordered.bam}.ASE.tsv" ]; then
        echo "Running ASEReadCounter on ${BAM} for SNP ${CHR}:${POS}"
        # Run GATK ASEReadCounter
        gatk3 \
          -T ASEReadCounter \
          -R "${FASTA}" \
          -I "${BAM}" \
          -sites "${SNP}" \
          -L ${SNP_INT} \
          -o "${BAM%.bam}.ASE.tsv" \
          -minDepth 10 \
          -U ALLOW_N_CIGAR_READS
    else
        echo "ASEReadCounter output already exists: ${BAM%.bam}.ASE.tsv"
    fi
done


# --- Concatenate into a mega TSV with a 'sample' column ---
OUT_MEGA="${OUT_LOC%/}/ASE_mega.tsv"
ASE_FILES=( "${OUT_LOC%/}/"*.ASE.tsv )

if [ ${#ASE_FILES[@]} -eq 0 ]; then
    echo "No .ASE.tsv files found in ${OUT_LOC}" >&2
    exit 1
fi

# Write header: prepend 'sample' to the first file's header
{
    printf "sample\t"
    head -n1 "${ASE_FILES[0]}"
} > "${OUT_MEGA}"

# Append rows from each file, adding sample name derived from filename
for f in "${ASE_FILES[@]}"; do
    base="$(basename "$f")"
    # sample name before ".reordered.ASE.tsv" or ".ASE.tsv"
    sample="${base%.reordered.ASE.tsv}"
    if [ "$sample" = "$base" ]; then
        sample="${base%.ASE.tsv}"
    fi

    # Skip header and prefix sample
    tail -n +2 "$f" | awk -v s="$sample" 'BEGIN{OFS="\t"}{print s,$0}' >> "${OUT_MEGA}"
done

echo "Created mega TSV: ${OUT_MEGA}"