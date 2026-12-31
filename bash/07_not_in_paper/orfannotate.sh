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
