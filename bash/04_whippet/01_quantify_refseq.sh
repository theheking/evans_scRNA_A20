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
