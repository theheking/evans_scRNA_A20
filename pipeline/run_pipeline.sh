#!/bin/bash
# Run steps 01-05 in order, from the per-capture count matrices to the processed and velocity .h5ad files.
# Steps 00 (Cell Ranger) and 00b (velocyto) run on the cluster beforehand; see README.md.
#
# Usage:  ./run_pipeline.sh            # all steps
#         ./run_pipeline.sh 02 04      # only the listed steps
# Paths come from config.yml; override with e.g. EVANS_DATA_DIR=/path ./run_pipeline.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
REPORTS="../results/reports"
mkdir -p "${REPORTS}"
STEPS=("$@"); [[ ${#STEPS[@]} -gt 0 ]] || STEPS=(01 02 03 04 05)

for s in "${STEPS[@]}"; do
  case "$s" in
    05) jupyter nbconvert --to notebook --execute 05_velocity.ipynb \
          --ExecutePreprocessor.timeout=-1 --output-dir "${REPORTS}" --output 05_velocity_executed.ipynb ;;
    *)  f=$(ls ${s}_*.Rmd)
        Rscript -e "rmarkdown::render('${f}', output_dir = '${REPORTS}', knit_root_dir = getwd(), envir = new.env())" ;;
  esac
  echo "== step ${s} done =="
done
