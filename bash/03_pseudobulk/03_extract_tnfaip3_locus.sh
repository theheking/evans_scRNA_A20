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


OUT_LOC="${PROJECT_DIR}/files/pseudobulk_bam/"
OUT_LOC_SUBBAM="${OUT_LOC}ap30/"
mkdir -p ${OUT_LOC_SUBBAM}
#subset only the reads that
for in in ${OUT_LOC}*.bam
do
    SAMPLE=$(basename $in .bam)
    echo "samtools view -@14 -b ${in} chr6:137865000-137885000 > ${OUT_LOC_SUBBAM}${SAMPLE}.a30.bam "
    samtools view -@14 -b ${in} chr6:137865000-137885000 > ${OUT_LOC_SUBBAM}${SAMPLE}.a30.bam 
    samtools index -@14 ${OUT_LOC_SUBBAM}${SAMPLE}.a30.bam
done


# chr6:137871211-137871211
