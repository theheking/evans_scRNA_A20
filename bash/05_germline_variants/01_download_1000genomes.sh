#!/bin/bash
# 1000 Genomes phased reference panel, one file per chromosome (needs internet access: run on a data-mover node)

# ---- Paths (set these for your system) ----
: "${DATA_DIR:?Set DATA_DIR to the folder with large references (reference/)}"

# qsub -I -l ncpus=1,mem=60GB,jobfs=20GB,storage=<storage> -q copyq
cd ${DATA_DIR}/reference/1000genomes/1000G_2504_high_coverage/20201028_3202_phased/
#make into for loop so only download if the file is niot present
for i in {22..1} X; do
    for ext in vcf.gz vcf.gz.tbi; do
        file="CCDG_14151_B01_GRM_WGS_2020-08-05_chr${i}.filtered.shapeit2-duohmm-phased.${ext}"
        if [ ! -f "$file" ]; then
            wget "https://ftp.1000genomes.ebi.ac.uk/vol1/ftp/data_collections/1000G_2504_high_coverage/working/20201028_3202_phased/${file}"
        fi
    done
done
# wget https://ftp.1000genomes.ebi.ac.uk/vol1/ftp/data_collections/1000G_2504_high_coverage/working/20201028_3202_phased/CCDG_14151_B01_GRM_WGS_2020-08-05_chrX.filtered.eagle2-phased.v2.vcf.gz.tbi
