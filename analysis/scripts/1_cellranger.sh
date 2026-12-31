#!/bin/bash

# ---- Paths (set these for your system) ----
: "${PROJECT_DIR:?Set PROJECT_DIR to the project folder (Cell Ranger outputs, files/, out/)}"
: "${SCRATCH_DIR:?Set SCRATCH_DIR to the folder with tools (bin/) and references (reference/)}"


#PBS -q normal
#PBS -P <project>
#PBS -l storage=<storage>
#PBS -l ncpus=12
#PBS -l mem=120GB
#PBS -l jobfs=30GB
#PBS -l walltime=48:00:00



###---------------
#Brief
###----------------
#1) take the fastq files as input
#2) no need for trimming as output from bam2fastq
#3) there are four interwoven steps
#4) cellranger first, calling of cells, splitting of files, bam2fastq then either whippet, kallisto OR STAR for input into proactiv
###---------------
#Set Variables 
###----------------
#Input
STAR_LOC="${SCRATCH_DIR}/refdata-gex-GRCh38-2024-A/star/"
DIR_LOCATION="${PROJECT_DIR}/"
mkdir -p ${DIR_LOCATION}
cd ${DIR_LOCATION}
LIBRARIES="${DIR_LOCATION}cellranger_files/library.csv"
JOBMODE="local"
SAMPLE_NAME="PBMC_NFKB_HTO"

REF_LOC="${SCRATCH_DIR}/reference/homo_sapiens_ensembl/"
REF_LOCATION="${SCRATCH_DIR}/reference/homo_sapiens_ensembl/singlecell"
INPUT_GTF="${REF_LOC}Homo_sapiens.GRCh38.77.gtf"
INPUT_FILTERED_GTF="${REF_LOC}Homo_sapiens.filtered.GRCh38.77.gtf"
INPUT_FILTERED_GTF_FINAL="${REF_LOC}Homo_sapiens.filtered.final.GRCh38.77.gtf"

#inptu fasta file 
INPUT_FASTA="${REF_LOC}Homo_sapiens.GRCh38.dna_sm.primary_assembly.fa"
REPEAT_MASKER="${SCRATCH_DIR}/weissman_crispr_pbody/files/hg38_rmsk.gtf"
REPEAT_MASKER_NOCHR="${SCRATCH_DIR}/weissman_crispr_pbody/files/hg38_rmsk.nochr.gtf"
FEATURE_REF="${DIR_LOCATION}cellranger_files/feature_library_totalseqC_add.csv"

module load samtools
cd ${REF_LOC}
# gunzip Homo_sapiens.GRCh38.77.gtf.gz Homo_sapiens.GRCh38.dna_sm.primary_assembly.fa.gz
# cellranger mkgtf ${INPUT_GTF} ${INPUT_FILTERED_GTF} --attribute=gene_biotype:protein_coding --attribute=gene_biotype:lncRNA  || exit 1
# grep -E '^(1|2|3|4|5|6|7|8|9|10|11|12|13|14|15|16|17|18|19|20|21|22|MT|X|Y)' ${INPUT_FILTERED_GTF} > ${INPUT_FILTERED_GTF_FINAL}
# cellranger mkref --genome="singlecell" --fasta=${INPUT_FASTA} --genes=${INPUT_FILTERED_GTF_FINAL} || exit 1 

echo ${SAMPLE_NAME} ${REF_LOCATION} ${LIBRARIES} ${FEATURE_REF} 
cd ${DIR_LOCATION}
cellranger count --id=${SAMPLE_NAME} \
                    --transcriptome=${REF_LOCATION} \
                    --libraries=${LIBRARIES} \
                    --jobmode=${JOBMODE} \
                    --feature-ref ${FEATURE_REF} \
                    --include-introns false \
                    --create-bam true


