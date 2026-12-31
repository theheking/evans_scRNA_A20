#!/bin/bash
#PBS -q normal
#PBS -P <project>
#PBS -l storage=<storage>
#PBS -l ncpus=12
#PBS -l mem=120GB
#PBS -l jobfs=30GB
#PBS -l walltime=24:00:00
#PBS -l wd
#PBS -j oe
#PBS -N velocyto_pbmc_nfkb

# ---- Paths (set these for your system) ----
: "${PROJECT_DIR:?Set PROJECT_DIR to the project folder (Cell Ranger outputs, files/, out/)}"
: "${SCRATCH_DIR:?Set SCRATCH_DIR to the folder with tools (bin/) and references (reference/)}"
: "${DATA_DIR:?Set DATA_DIR to the folder with large references (reference/)}"


###############################################################################
# 0. Overview
# This script:
#   - loads required modules / env
#   - runs velocyto run10x on each Cell Ranger output directory
#   - writes .loom files for downstream RNA velocity (scVelo, velocyto.R, etc)
#
# Expected input per sample directory (e.g. ${CELLRANGER_OUT_BASE}/PBMC_NFKB_HTO_CHR):
#   PBMC_NFKB_HTO_CHR/
#       ├─ outs/
#       │    ├─ possorted_genome_bam.bam
#       │    ├─ filtered_feature_bc_matrix/
#       │    └─ filtered_feature_bc_matrix/barcodes.tsv.gz
#       │
#       └─ ... (rest of Cell Ranger output)
#
# Output:
#   ${OUTDIR}/${SAMPLE}.loom
#
# Notes:
#   velocyto needs:
#     - genome annotation GTF (genes, exons)
#     - (optional but recommended) repeat masker/blacklist GTF to mask repeats
###############################################################################

########################
# 1. User-set variables
########################

# top-level working dir for this project
WORKDIR="${PROJECT_DIR}/"
mkdir -p "${WORKDIR}"

# where individual cellranger 'count' runs live (one dir per sample)
# e.g. PBMC_NFKB_HTO_CHR, POOL1_CHR, POOL2_CHR etc
CELLRANGER_OUT_BASE="${PROJECT_DIR}/"

# list of samples you want to run velocyto on
# (must match the folder names you gave to --id in `cellranger count`)
SAMPLES=(
    "CAP1_CHR"
    "POOL1_CHR"
    "POOL2_CHR"
    # "CAP1_CHR"
)

# reference / annotation files
REF_LOC="${DATA_DIR}/reference/homo_sapiens_ensembl/"
GENOME_GTF="${REF_LOC}Homo_sapiens.filtered.final.GRCh38.77.gtf"   # intron/exon annotation
REPEAT_MASKER_GTF="${DATA_DIR}/brain_organoid_cesar/files/hg38_repeats_repeatMasker_allTracks.gtf"

# output directory for velocyto loom files
OUTDIR="${WORKDIR}/velocyto_loom/"
mkdir -p "${OUTDIR}"

########################
# 2. Environment setup
########################
source ${DATA_DIR}/miniconda3/etc/profile.d/conda.sh

conda activate ${SCRATCH_DIR}/conda_envs/velocyto_env_py310
# Load modules. Adjust if velocyto/scvelo is in a conda env instead.
module load samtools

# If you have a conda env with velocyto, activate it here:
# module load miniconda3
# source activate velocyto_env

# sanity check logging
echo "Job started on $(date)"
echo "Workdir: ${WORKDIR}"
echo "Samples: ${SAMPLES[@]}"
echo "GTF: ${GENOME_GTF}"
echo "Repeatmask: ${REPEAT_MASKER_GTF}"
echo ""

########################
# 3. Loop over samples
########################

echo "----------"
echo "Processing sample: ${SAMPLE}"
SAMPLE_DIR="${CELLRANGER_OUT_BASE}/${SAMPLE}/"

BAM="${SAMPLE_DIR}/possorted_genome_bam.bam"
BARCODE_DIR="${SAMPLE_DIR}/filtered_feature_bc_matrix"

if [[ ! -f "${BAM}" ]]; then
    echo "[ERROR] BAM not found for ${SAMPLE}: ${BAM}" 1>&2
    continue
fi
if [[ ! -d "${BARCODE_DIR}" ]]; then
    echo "[ERROR] filtered_feature_bc_matrix not found for ${SAMPLE}: ${BARCODE_DIR}" 1>&2
    continue
fi
if [[ ! -f "${GENOME_GTF}" ]]; then
    echo "[ERROR] Genome GTF does not exist: ${GENOME_GTF}" 1>&2
    exit 1
fi
if [[ ! -f "${REPEAT_MASKER_GTF}" ]]; then
    echo "[WARN] Repeat masker GTF not found: ${REPEAT_MASKER_GTF}"
    echo "       Will run velocyto without -m mask file."
    USE_MASK=0
else
    USE_MASK=1
fi

cd "${SAMPLE_DIR}"

velocyto run10x \
    --verbose \
    --samtools-threads 12 \
    -m "${REPEAT_MASKER_GTF}" \
    "${SAMPLE_DIR}" \
    "${GENOME_GTF}"

# velocyto by default drops a .loom in the cwd, usually named like:
#   ${SAMPLE}.loom  OR  ${SAMPLE}.loom.gz / ${SAMPLE}_loom.loom
# We'll try to move any loom it just made into OUTDIR with a clean name.
NEW_LOOM=$(ls -1 *.loom 2>/dev/null | head -n 1)

if [[ -n "${NEW_LOOM}" ]]; then
    mv "${NEW_LOOM}" "${OUTDIR}/${SAMPLE}.loom"
    echo "Saved loom: ${OUTDIR}/${SAMPLE}.loom"
else
    echo "[WARN] No loom file found for ${SAMPLE} after velocyto."
fi

echo "Finished ${SAMPLE} at $(date)"
echo "----------"

