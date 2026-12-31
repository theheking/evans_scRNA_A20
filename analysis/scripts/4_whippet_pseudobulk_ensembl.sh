#!/bin/bash

# ---- Paths (set these for your system) ----
: "${PROJECT_DIR:?Set PROJECT_DIR to the project folder (Cell Ranger outputs, files/, out/)}"
: "${SCRATCH_DIR:?Set SCRATCH_DIR to the folder with tools (bin/) and references (reference/)}"
: "${DATA_DIR:?Set DATA_DIR to the folder with large references (reference/)}"


#PBS -q normal
#PBS -P <project>
#PBS -l storage=<storage>
#PBS -l ncpus=2
#PBS -l mem=20GB
#PBS -l jobfs=10GB
#PBS -l walltime=48:00:00


module load java
whippet_loc="${PROJECT_DIR}/files/pseudobulk_whippet_ensembl/"
fastq_loc="${PROJECT_DIR}/files/pseudobulk_fastq/"
OUT_LOC="${PROJECT_DIR}/files/pseudobulk_bam/"
#reverse
picard_path="${SCRATCH_DIR}/bin/picard/build/libs/picard.jar"
WHIPPET_QUANT="${SCRATCH_DIR}/bin/Whippet.jl/bin/whippet-quant.jl"
WHIPPET_IND="${SCRATCH_DIR}/bin/Whippet.jl/bin/whippet-index.jl"

cd ${DATA_DIR}/reference/
mkdir -p Homo_sapiens_GRCh38_115
cd Homo_sapiens_GRCh38_115
# wget https://ftp.ensembl.org/pub/release-115/fasta/homo_sapiens/dna/Homo_sapiens.GRCh38.dna.primary_assembly.fa.gz
# wget https://ftp.ensembl.org/pub/release-115/gtf/homo_sapiens/Homo_sapiens.GRCh38.115.gtf.gz
FASTA="${DATA_DIR}/reference/Homo_sapiens_GRCh38_115/Homo_sapiens.GRCh38.dna.primary_assembly.fa.gz"
GTF="${DATA_DIR}/reference/Homo_sapiens_GRCh38_115/Homo_sapiens.GRCh38.115.gtf.gz"
WHIPPET_INDEX_LOC="${DATA_DIR}/reference/Homo_sapiens_GRCh38_115/Homo_sapiens.GRCh38.whippet.jls"
# samtools faidx ${FASTA}


mkdir -p ${whippet_loc} ${fastq_loc}
${SCRATCH_DIR}/bin/julia-1.6.7/bin/julia ${WHIPPET_IND} --suppress-low-tsl --fasta ${FASTA} --gtf ${GTF} -x ${WHIPPET_INDEX_LOC%.jls}

for i in `ls ${OUT_LOC}*out.bam`
do
    SAMPLE=$(basename $i .bam)
    whippet_loc_final="${whippet_loc}${SAMPLE%.bam*}"
    gene_file="$whippet_loc_final.gene.tpm.gz"
    FASTQ="${fastq_loc}${SAMPLE%.bam*}.fastq.gz"
    echo $gene_file $FASTQ $whippet_loc_final
    if [ ! -f ${gene_file} ]; then
        echo "java -jar ${picard_path} SamToFastq -I $i -F $FASTQ"
        echo "${SCRATCH_DIR}/bin/julia-1.6.7/bin/julia ${WHIPPET_QUANT} --biascorrect -x ${WHIPPET_INDEX_LOC} -o ${whippet_loc_final} ${FASTQ}"
        # java -jar ${picard_path} SamToFastq -I $i -F $FASTQ
        ${SCRATCH_DIR}/bin/julia-1.6.7/bin/julia ${WHIPPET_QUANT} --biascorrect -x ${WHIPPET_INDEX_LOC} -o ${whippet_loc_final} ${FASTQ}
    else
        echo "whippet ${whippet_loc_final} exists"
    fi
done




#need to compare CD4+ between 
#julia bin/whippet-delta.jl -a sample1-r1.psi.gz,sample1-r2.psi.gz -b sample2-r1.psi.gz,sample2-r2.psi.gz
#../pseudobulk_whippet_old/FATHER_CD8+_T_cells.sortedByCoord.out.psi.gz  ../pseudobulk_whippet_old/P1_postSCTx_CD8+_T_cells.sortedByCoord.out.psi.gz
# ../pseudobulk_whippet_old/BROTHER_CD8+_T_cells.sortedByCoord.out.psi.gz  ../pseudobulk_whippet_old/P1_preSCTx_CD8+_T_cells.sortedByCoord.out.psi.gz
#compare between CD4+ P1_postSCTx_CD8+_T_cells.sortedByCoord.out.psi.gz and all others
# whippet_loc="${PROJECT_DIR}/files/pseudobulk_whippet_old/"
${SCRATCH_DIR}/bin/julia-1.6.7/bin/julia ${SCRATCH_DIR}/bin/Whippet.jl/bin/whippet-delta.jl -a ${whippet_loc}/P1_preSCTx_CD4+_T_cells.sortedByCoord.out.psi.gz, -b ${whippet_loc}/FATHER_CD4+_T_cells.sortedByCoord.out.psi.gz,${whippet_loc}/BROTHER_CD4+_T_cells.sortedByCoord.out.psi.gz,${whippet_loc}/P1_postSCTx_CD4+_T_cells.sortedByCoord.out.psi.gz
${SCRATCH_DIR}/bin/julia-1.6.7/bin/julia ${SCRATCH_DIR}/bin/Whippet.jl/bin/whippet-delta.jl -a P1_preSCTx_CD4+_T_cells.sortedByCoord.out.psi.gz, -b P1_postSCTx_CD4+_T_cells.sortedByCoord.out.psi.gz,MOTHER_CD8+_T_cells.sortedByCoord.out.psi.gz



#test out the ORFannotate 
cd ${PROJECT_DIR}/ORFannotate/
GENOME="${DATA_DIR}/reference/Homo_sapiens_GRCh38_115/Homo_sapiens.GRCh38.dna.primary_assembly.fa"
python ORFannotate.py --gtf ./tnfaip3/tnfaip3.gtf --fa ${GENOME} --outdir output/ --species human

