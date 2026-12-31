#!/bin/bash
#PBS -q normal
#PBS -P <project>
#PBS -l storage=<storage>
#PBS -l ncpus=2
#PBS -l mem=40GB
#PBS -l jobfs=20GB
#PBS -l walltime=48:00:00
#PBS -m be
#PBS -j oe

# ---- Paths (set these for your system) ----
: "${PROJECT_DIR:?Set PROJECT_DIR to the project folder (Cell Ranger outputs, files/, out/)}"
: "${SCRATCH_DIR:?Set SCRATCH_DIR to the folder with tools (bin/) and references (reference/)}"
: "${DATA_DIR:?Set DATA_DIR to the folder with large references (reference/)}"




path="${SCRATCH_DIR}/Monopogen"
cd ${PROJECT_DIR}/
bamlist="${PROJECT_DIR}/files/bam.lst"
# python3 ${path}/src/Monopogen.py preProcess -b ${bamlist} -o out -a ${path}/apps -t 4
REGION_LIST="${PROJECT_DIR}/files/region.lst"

REFERENCE="${SCRATCH_DIR}/reference/GRCh38-GENCODEv44_build/Homo_sapiens.GRCh38.dna.primary_assembly.fa.modified"


# NONE="NONE"
python3 ${path}/src/Monopogen.py germline \
    -a ${path}/apps -t 8  -r ${REGION_LIST} \
    -p ${DATA_DIR}/reference/1000genomes/1000G_2504_high_coverage/20201028_3202_phased/ \
    -g ${REFERENCE} -s all -o out --norun TRUE


