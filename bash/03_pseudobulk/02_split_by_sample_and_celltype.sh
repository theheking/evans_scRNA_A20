#!/bin/bash
#PBS -q normal
#PBS -P <project>
#PBS -l storage=<storage>
#PBS -l ncpus=12
#PBS -l mem=120GB
#PBS -l jobfs=30GB
#PBS -l walltime=48:00:00

# ---- Paths (set these for your system) ----
: "${PROJECT_DIR:?Set PROJECT_DIR to the project folder (Cell Ranger outputs, files/, out/)}"
: "${SCRATCH_DIR:?Set SCRATCH_DIR to the folder with tools (bin/) and references (reference/)}"
: "${SHARED_DATA_DIR:?Set SHARED_DATA_DIR to the folder with the Whippet genome index (genomes/)}"
: "${PROJECT_DATA_DIR:?Set PROJECT_DATA_DIR to the persistent project storage}"


SCRIPT="${PROJECT_DIR}/bash/03_pseudobulk/02_split_by_sample_and_celltype.sh"
cd ${PROJECT_DIR}/files/pseudobulk/
# c=0
for i in *.csv
do
# #if the count is between 10 and 20 run 
#     if [ $c -ge 10 ] && [ $c -lt 20 ]
#     then
    echo qsub -v SAMPLE="${i%.csv}" ${SCRIPT} 
    qsub -v SAMPLE="${i%.csv}" ${SCRIPT}
    # fi
    # c=$((c+1))
done

module load samtools/1.9

#TNFAIP3
# SAMPLE="P1_postSCTx"
#use sam tools to only extract the reads from the gene of interest
#create three csv files of cellbarcodes for each samples


###bash version
# Save the header lines of the bam file with LMOs
#find all the bam files 

LOC="${PROJECT_DIR}/"
IN_LOC_LIST="${PROJECT_DIR}/files/pseudobulk/"
OUT_LOC="${PROJECT_DIR}/files/pseudobulk_bam/"

BAM_FILE="${PROJECT_DIR}/files/merged_possorted_genome.deduplicated.bam"
#one example of bam file
GDATA_LOC="${PROJECT_DATA_DIR}/"
FILTERED_SAM_BODY="${GDATA_LOC}${SAMPLE}filtered_SAM_body"
FILTERED_SAM="${SAMPLE}filtered.sam"
SAM_HEADER="${OUT_LOC}possorted_genome_bam.header.sam"
SAMPLE_SAM_HEADER="${OUT_LOC}${SAMPLE}possorted_genome_bam.header.sam"
OUTPUT_FILE_BAM="${OUT_LOC}${SAMPLE}.sortedByCoord.out.bam"
CELL_FILE="${IN_LOC_LIST}${SAMPLE}.csv"
echo ${CELL_FILE} ${OUTPUT_FILE_BAM} ${BAM_FILE}


whippet_loc="${PROJECT_DIR}/files/pseudobulk_whippet/"
fastq_loc="${PROJECT_DIR}/files/pseudobulk_fastq/"
OUT_LOC="${PROJECT_DIR}/files/pseudobulk_bam/"
#reverse
picard_path="${SCRATCH_DIR}/bin/picard/build/libs/picard.jar"
WHIPPET_QUANT="${SCRATCH_DIR}/bin/Whippet.jl/bin/whippet-quant.jl"
WHIPPET_INDEX_LOC="${SHARED_DATA_DIR}/genomes/Hsa38/Homo_sapiens.GRCh38.102_whippet.jls"

whippet_loc_final="${whippet_loc}${SAMPLE}"
gene_file="$whippet_loc_final.gene.tpm.gz"
FASTQ="${fastq_loc}${SAMPLE}.fastq.gz"

echo "java -jar ${picard_path} SamToFastq -I $OUTPUT_FILE_BAM -F $FASTQ"


mkdir -p ${OUT_LOC}
cd ${OUT_LOC}


#extract the header of the file
# samtools view -H ${BAM_FILE} > ${SAM_HEADER}
#create a new line in the SAM header file to add then infomation about pseudobulk to another file
NEW_LINE="@CO\tID:${SAMPLE}\tSM:${SAMPLE}\tPL:10X"
scp ${SAM_HEADER} ${SAMPLE_SAM_HEADER}
#append the new line to the file add the end
sed -i -e '$a\'$'\n'"${NEW_LINE}" ${SAMPLE_SAM_HEADER}

#loop through every bam file
# Filter alignments using filter.txt. Use LC_ALL=C to set C locale instead of UTF-8
#search in every bam file for the cell barcodes in the cell file
samtools view -@48 ${BAM_FILE} | LC_ALL=C grep -F -f ${CELL_FILE} > ${FILTERED_SAM_BODY}

# Combine header and body
cat ${SAM_HEADER} ${FILTERED_SAM_BODY} > ${FILTERED_SAM}

# Convert filtered.sam to BAM format
samtools view -@14 -b ${FILTERED_SAM} > ${OUTPUT_FILE_BAM}

# Remove intermediate files
rm ${FILTERED_SAM_BODY} ${FILTERED_SAM} ${SAMPLE_SAM_HEADER}

# Index the BAM file
samtools index -@14 ${OUTPUT_FILE_BAM}

mkdir -p ${whippet_loc} ${fastq_loc}


java -jar ${picard_path} SamToFastq -I $OUTPUT_FILE_BAM -F $FASTQ
${SCRATCH_DIR}/bin/julia-1.6.7/bin/julia ${WHIPPET_QUANT} --biascorrect -x ${WHIPPET_INDEX_LOC} -o ${whippet_loc_final} ${FASTQ}

