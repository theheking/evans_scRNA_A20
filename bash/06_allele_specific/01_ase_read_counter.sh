#!/bin/bash
#PBS -q normal
#PBS -P <project>
#PBS -l storage=<storage>
#PBS -l ncpus=2
#PBS -l mem=20GB
#PBS -l jobfs=10GB
#PBS -l walltime=48:00:00

# ---- Paths (set these for your system) ----
: "${PROJECT_DIR:?Set PROJECT_DIR to the project folder (Cell Ranger outputs, files/, out/)}"
: "${SCRATCH_DIR:?Set SCRATCH_DIR to the folder with tools (bin/) and references (reference/)}"
: "${DATA_DIR:?Set DATA_DIR to the folder with large references (reference/)}"
: "${SHARED_DATA_DIR:?Set SHARED_DATA_DIR to the folder with the Whippet genome index (genomes/)}"


module load java bcftools samtools htslib
# Allele-specific read counts (GATK ASEReadCounter) at the sites from 05_germline_variants/06_filter_proband_only.sh.
# Output: ASE_mega.tsv, read by analysis/02_tnfaip3/03_variants_and_allele_specific_expression.Rmd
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
