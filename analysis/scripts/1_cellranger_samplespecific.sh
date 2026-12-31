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
JOBMODE="local"

REF_LOC="${SCRATCH_DIR}/reference/homo_sapiens_ensembl/"
REF_LOCATION="${SCRATCH_DIR}/reference/homo_sapiens_ensembl/singlecell"
INPUT_GTF="${REF_LOC}Homo_sapiens.GRCh38.77.gtf"
INPUT_FILTERED_GTF="${REF_LOC}Homo_sapiens.filtered.GRCh38.77.gtf"
INPUT_FILTERED_GTF_FINAL="${REF_LOC}Homo_sapiens.filtered.final.GRCh38.77.gtf"

#inptu fasta file 
INPUT_FASTA="${REF_LOC}Homo_sapiens.GRCh38.dna_sm.primary_assembly.fa"
REPEAT_MASKER="${SCRATCH_DIR}/weissman_crispr_pbody/files/hg38_rmsk.gtf"
REPEAT_MASKER_NOCHR="${SCRATCH_DIR}/weissman_crispr_pbody/files/hg38_rmsk.nochr.gtf"

module load samtools
cd ${REF_LOC}
# gunzip Homo_sapiens.GRCh38.77.gtf.gz Homo_sapiens.GRCh38.dna_sm.primary_assembly.fa.gz
# cellranger mkgtf ${INPUT_GTF} ${INPUT_FILTERED_GTF} --attribute=gene_biotype:protein_coding --attribute=gene_biotype:lncRNA  || exit 1
# grep -E '^(1|2|3|4|5|6|7|8|9|10|11|12|13|14|15|16|17|18|19|20|21|22|MT|X|Y)' ${INPUT_FILTERED_GTF} > ${INPUT_FILTERED_GTF_FINAL}
# cellranger mkref --genome="singlecell" --fasta=${INPUT_FASTA} --genes=${INPUT_FILTERED_GTF_FINAL} || exit 1 
# # Create reference package
# Genome metadata
genome="GRCh38"
version="2024-A"
fasta_modified="GRCh38-GENCODEv44_build/Homo_sapiens.GRCh38.dna.primary_assembly.fa.modified"
gtf_filtered="GRCh38-GENCODEv44_build/gencode.v44.primary_assembly.annotation.gtf.filtered"
cd ${SCRATCH_DIR}/reference/
# cellranger mkref --ref-version="$version" \
#     --genome="$genome" --fasta="$fasta_modified" --genes="$gtf_filtered" \
#     --nthreads=12
 

SAMPLE_NAME="CAP1"
LIBRARIES="${DIR_LOCATION}cellranger_files/library_CAP1.csv"
FEATURE_REF="${DIR_LOCATION}cellranger_files/feature_library_HTO.csv"
SAMPLE_NAME="${SAMPLE_NAME}_CHR"

echo ${SAMPLE_NAME} ${REF_LOCATION} ${LIBRARIES} ${FEATURE_REF} 
cd ${DIR_LOCATION}



REF_LOCATION="${SCRATCH_DIR}/reference/GRCh38/"
cellranger count --id=${SAMPLE_NAME} \
                    --transcriptome=${REF_LOCATION} \
                    --libraries=${LIBRARIES} \
                    --jobmode=${JOBMODE} \
                    --include-introns false \
                    --create-bam true


SAMPLE_NAME="POOL1"
LIBRARIES="${DIR_LOCATION}cellranger_files/library_pool1.csv"
FEATURE_REF="${DIR_LOCATION}cellranger_files/feature_library_HTO.csv"
SAMPLE_NAME="${SAMPLE_NAME}_CHR"

echo ${SAMPLE_NAME} ${REF_LOCATION} ${LIBRARIES} ${FEATURE_REF} 
cd ${DIR_LOCATION}

cellranger count --id=${SAMPLE_NAME} \
                    --transcriptome=${REF_LOCATION} \
                    --libraries=${LIBRARIES} \
                    --jobmode=${JOBMODE} \
                    --feature-ref ${FEATURE_REF} \
                    --include-introns false \
                    --create-bam true

SAMPLE_NAME="POOL2"
LIBRARIES="${DIR_LOCATION}cellranger_files/library_pool2.csv"
FEATURE_REF="${DIR_LOCATION}cellranger_files/feature_library_HTO.csv"
SAMPLE_NAME="${SAMPLE_NAME}_CHR"

echo ${SAMPLE_NAME} ${REF_LOCATION} ${LIBRARIES} ${FEATURE_REF} 
cd ${DIR_LOCATION}
cellranger count --id=${SAMPLE_NAME} \
                    --transcriptome=${REF_LOCATION} \
                    --libraries=${LIBRARIES} \
                    --jobmode=${JOBMODE} \
                    --feature-ref ${FEATURE_REF} \
                    --include-introns false \
                    --create-bam true


cellranger aggr --id=PBMC_NFKB_HTO_POOLED_ \
                    --csv=${DIR_LOCATION}cellranger_files/aggregate.csv \
                    --normalize=none

# Extract unique gene names from GTF file based on specified gene types
GTF_FILE="${SCRATCH_DIR}/reference/GRCh38/genes/genes.gtf"
OUTPUT_GENES="${SCRATCH_DIR}/reference/GRCh38/genes/unique_genes.txt"
GENE_TYPES="IG_C_gene IG_D_gene IG_J_gene IG_LV_gene IG_V_gene IG_V_pseudogene IG_J_pseudogene IG_C_pseudogene TR_C_gene TR_D_gene TR_J_gene TR_V_gene TR_V_pseudogene TR_J_pseudogene"

awk -v gene_types="$GENE_TYPES" '
BEGIN {
    split(gene_types, types, " ");
    for (i in types) {
        type_map[types[i]] = 1;
    }
}
$3 == "gene" && $0 ~ /gene_type/ {
    match($0, /gene_name "([^"]+)"/, gene_name);
    match($0, /gene_type "([^"]+)"/, gene_type);
    if (type_map[gene_type[1]]) {
        genes[gene_name[1]] = 1;
    }
}
END {
    for (gene in genes) {
        print gene;
    }
}' $GTF_FILE > $OUTPUT_GENES