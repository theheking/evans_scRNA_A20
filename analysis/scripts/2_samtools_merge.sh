#!/bin/bash

# ---- Paths (set these for your system) ----
: "${PROJECT_DIR:?Set PROJECT_DIR to the project folder (Cell Ranger outputs, files/, out/)}"
: "${SCRATCH_DIR:?Set SCRATCH_DIR to the folder with tools (bin/) and references (reference/)}"



#PBS -q megamem
#PBS -P <project>
#PBS -l storage=<storage>
#PBS -l ncpus=1
#PBS -l mem=1200GB
#PBS -l walltime=48:00:00
#create  folder with all the libraries csv files
###get the bed file from the peak calling from negative control

#take example bam file ESR1
#tag with the regions using umitools
module load samtools bedtools
module load htslib
module load java

# module load python3/3.12.1 openmpi/4.0.2 hdf5/1.10.5
# module load intel-ccl/2021.11.2 gcc/13.2.0
# python3 -m pip install -v --no-binary :all: --user mpi4py
#perform this on the large rpe1 file
# #merge every bam file from rpe 1
#find all the bam files
BAM_FILES=`ls ${PROJECT_DIR}/*POOL*CHR*/outs/possorted_genome_bam.bam ${PROJECT_DIR}/*CAP1*CHR*/outs/possorted_genome_bam.bam`
cd ${PROJECT_DIR}/files/
BAM_FILE="${PROJECT_DIR}/files/merged_possorted_genome_bam.bam"

#merge all the bam files
samtools merge -@48 -f ${BAM_FILE} ${BAM_FILES}
# #optimise the running time
samtools index ${BAM_FILE}




cellbarcode_tag="CR"
umi_tag="UB"
remove_duplicates="false"
picard_path="${SCRATCH_DIR}/bin/picard/build/libs/picard.jar"
bam_loc_dedup="${PROJECT_DIR}/files/"


SAMPLE=$(basename $BAM_FILE)
#remove _bam.bam
SAMPLE=${SAMPLE%_bam.bam*}
outfile_path="${bam_loc_dedup}${SAMPLE%.bam*}.deduplicated.bam"
tmp_bam="${bam_loc_dedup}${SAMPLE%.bam*}.cbcorrected.tmp.bam"
metrics_path="${bam_loc_dedup}${SAMPLE%.bam*}.deduplicated.txt"
echo $outfile_path $tmp_bam $metrics_path
cmnd="samtools view -h ${BAM_FILE} | sed 's/\(CB:Z:[ACGT]\{16\}\)-1/\1/' | samtools view -b -o ${tmp_bam} -"
# samtools view -h ${BAM_FILE} | sed 's@\\(CB:Z:[ACGT]\\{9\\}\\)_\\([ACGT]\\{9\\}\\)_\\([ACGT]\\{9\\}\\)@\\1-\\2-\\3@' | samtools view -b -o ${tmp_bam} -
cmnd="java -jar ${picard_path} MarkDuplicates -I ${tmp_bam} --BARCODE_TAG ${cellbarcode_tag} --CREATE_INDEX true --MOLECULAR_IDENTIFIER_TAG ${umi_tag} --REMOVE_DUPLICATES ${remove_duplicates} -O ${outfile_path} -M ${metrics_path}"
echo $cmnd
java -jar ${picard_path} MarkDuplicates -I ${tmp_bam} --BARCODE_TAG ${cellbarcode_tag} --CREATE_INDEX true --MOLECULAR_IDENTIFIER_TAG ${umi_tag} --REMOVE_DUPLICATES ${remove_duplicates} -O ${outfile_path} -M ${metrics_path}

