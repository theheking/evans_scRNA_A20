#!/usr/bin/env bash

# ---- Paths (set these for your system) ----
: "${PROJECT_DIR:?Set PROJECT_DIR to the project folder (Cell Ranger outputs, files/, out/)}"
: "${SCRATCH_DIR:?Set SCRATCH_DIR to the folder with tools (bin/) and references (reference/)}"

set -euo pipefail
shopt -s nullglob

# --- EDIT if needed ---
JULIA="${SCRATCH_DIR}/bin/julia-1.6.7/bin/julia"
WHIPPET_DELTA="${SCRATCH_DIR}/bin/Whippet.jl/bin/whippet-delta.jl"
PSI_DIR="${PROJECT_DIR}/files/pseudobulk_whippet/"                              # directory containing the *.psi.gz files
PSI_DIR="${PROJECT_DIR}/files/pseudobulk_whippet_old/"                              # directory containing the *.psi.gz files
OUT_DIR="whippet_delta_out"              # where to write *.diff.gz results
OUT_DIR="whippet_delta_ens"              # where to write *.diff.gz results
LOG="${OUT_DIR}/run.log"
# ----------------------

mkdir -p "${OUT_DIR}"

# Find all P1_preSCTx cell-type PSI files and loop
for A_PATH in "${PSI_DIR}"/P1_preSCTx_*".sortedByCoord.out.psi.gz"; do
  # e.g. P1_preSCTx_CD4+_T_cells.sortedByCoord.out.psi.gz
  A_FILE="$(basename "$A_PATH")"
  # Extract cell-type stem: CD4+_T_cells (drop prefix/suffix)
  STEM="${A_FILE#P1_preSCTx_}"
  STEM="${STEM%%.sortedByCoord.out.psi.gz}"
  echo $STEM
  # Build group B: same cell type in each condition if present, else fall back to bulk sample for that condition
  B_CANDIDATES=()
  for COND in P1_postSCTx FATHER; do
    CAND1="${PSI_DIR}/${COND}_${STEM}.sortedByCoord.out.psi.gz"
    CAND2="${PSI_DIR}/${COND}.sortedByCoord.out.psi.gz"
    if [[ -f "$CAND1" ]]; then
      B_CANDIDATES+=("$CAND1")
    elif [[ -f "$CAND2" ]]; then
      B_CANDIDATES+=("$CAND2")
    fi
  done

  if [[ ${#B_CANDIDATES[@]} -eq 0 ]]; then
    echo "[WARN] No group-B PSI files found for cell type '${STEM}'. Skipping." | tee -a "$LOG"
    continue
  fi

  # CSV lists for whippet
  IFS=, read -r -a A_LIST <<< "$A_PATH"        # A can be multiple replicates; here it's one file
  B_CSV=$(IFS=, ; echo "${B_CANDIDATES[*]}")

  # Output name per cell type
  OUT="${OUT_DIR}/${STEM}.diff.gz"

  # Log and run
  echo "[INFO] $(date) CellType=${STEM}" | tee -a "$LOG"
  echo "  A: ${A_PATH}"                        | tee -a "$LOG"
  echo "  B: ${B_CANDIDATES[*]}"               | tee -a "$LOG"
  echo "  -> ${OUT}"                            | tee -a "$LOG"

  "${JULIA}" "${WHIPPET_DELTA}" \
    -a "${A_PATH}," \
    -b "${B_CSV}" \
    -o "${OUT}"

done


echo "[DONE] Results in ${OUT_DIR}/"
ls -1 "${OUT_DIR}"/*.diff.gz 2>/dev/null || true

#do a TNFAIP3 specific extraction
# out="TNFAIP3.delta.tsv"
#        $1=="TNFAIP3" || $1=="ENSG00000118503" { print ct,$0 }' >> "$out"; done
#        $1=="TNFAIP3" || $1=="ENSG00000118503" { print ct,$0 }' >> "$out"; done

out="TNFAIP3.delta.tsv"
#just extract TNFAIP3 results  zcat B_cells.diff.gz | grep TNFAIP3 | head
# TNFAIP3	4	chr6:137867259-137867494	+	AF	0.97578	0.99761	-0.021824	0.906	K3	1.6367
# TNFAIP3	5	chr6:137867495-137867518	+	AD	0.64205	0.62174	0.020308	0.556	K3	1.6367
# TNFAIP3	6	chr6:137867519-137867542	+	AD	0.63824	0.5974	0.040841	0.628	K3	1.6367
# TNFAIP3	7	chr6:137867543-137868241	+	AD	0.52413	0.58963	-0.065504	0.684	K3	1.3803
for f in ${OUT_DIR}/*.diff.gz; do ct=$(basename "$f" .diff.gz); zcat "$f" | awk -v ct="$ct" '
       $1=="TNFAIP3" || $1=="ENSG00000118503" { print ct,$0 }' >> "$out"; done

###just compare non-carriers vs carriers for TNFAIP3
# --- EDIT if needed ---
JULIA="${SCRATCH_DIR}/bin/julia-1.6.7/bin/julia"
WHIPPET_DELTA="${SCRATCH_DIR}/bin/Whippet.jl/bin/whippet-delta.jl"
# PSI_DIR="${PROJECT_DIR}/files/pseudobulk_whippet/"                              # directory containing the *.psi.gz files
OUT_DIR="whippet_delta_out_nc_car"              # where to write *.diff.gz results
OUT_DIR="whippet_delta_out_nc_car_ens"              # where to write *.diff.gz results

LOG="${OUT_DIR}/run.log"
# ----------------------

mkdir -p "${OUT_DIR}"

# Find all P1_preSCTx cell-type PSI files and loop
for A_PATH in "${PSI_DIR}"/P1_preSCTx_*".sortedByCoord.out.psi.gz"; do
  # e.g. P1_preSCTx_CD4+_T_cells.sortedByCoord.out.psi.gz
  A_FILE="$(basename "$A_PATH")"
  # Extract cell-type stem: CD4+_T_cells (drop prefix/suffix)
  STEM="${A_FILE#P1_preSCTx_}"
  STEM="${STEM%%.sortedByCoord.out.psi.gz}"
  echo $STEM
  
  # Build group A: collect all matching cell types from multiple conditions
  A_CANDIDATES=("$A_PATH")  # Start with the original P1_preSCTx file
  for COND in BROTHER MOTHER; do
    CAND1="${PSI_DIR}/${COND}_${STEM}.sortedByCoord.out.psi.gz"
    CAND2="${PSI_DIR}/${COND}.sortedByCoord.out.psi.gz"
    if [[ -f "$CAND1" ]]; then
      A_CANDIDATES+=("$CAND1")
    elif [[ -f "$CAND2" ]]; then
      A_CANDIDATES+=("$CAND2")
    fi
  done
  
  # Build group B: same cell type in each condition if present, else fall back to bulk sample for that condition
  B_CANDIDATES=()
  for COND in P1_postSCTx FATHER; do
    CAND1="${PSI_DIR}/${COND}_${STEM}.sortedByCoord.out.psi.gz"
    CAND2="${PSI_DIR}/${COND}.sortedByCoord.out.psi.gz"
    if [[ -f "$CAND1" ]]; then
      B_CANDIDATES+=("$CAND1")
    elif [[ -f "$CAND2" ]]; then
      B_CANDIDATES+=("$CAND2")
    fi
  done

  if [[ ${#B_CANDIDATES[@]} -eq 0 ]]; then
    echo "[WARN] No group-B PSI files found for cell type '${STEM}'. Skipping." | tee -a "$LOG"
    continue
  fi

  # CSV lists for whippet
  A_CSV=$(IFS=, ; echo "${A_CANDIDATES[*]}")
  B_CSV=$(IFS=, ; echo "${B_CANDIDATES[*]}")

  # Output name per cell type
  OUT="${OUT_DIR}/${STEM}.diff.gz"

  # Log and run
  echo "[INFO] $(date) CellType=${STEM}" | tee -a "$LOG"
  echo "  A: ${A_CANDIDATES[*]}"              | tee -a "$LOG"
  echo "  B: ${B_CANDIDATES[*]}"               | tee -a "$LOG"
  echo "  -> ${OUT}"                            | tee -a "$LOG"

  "${JULIA}" "${WHIPPET_DELTA}" \
    -a "${A_CSV}" \
    -b "${B_CSV}" \
    -o "${OUT}"

done






out="TNFAIP3.delta.tsv"
#just extract TNFAIP3 results  zcat B_cells.diff.gz | grep TNFAIP3 | head
# TNFAIP3	4	chr6:137867259-137867494	+	AF	0.97578	0.99761	-0.021824	0.906	K3	1.6367
# TNFAIP3	5	chr6:137867495-137867518	+	AD	0.64205	0.62174	0.020308	0.556	K3	1.6367
# TNFAIP3	6	chr6:137867519-137867542	+	AD	0.63824	0.5974	0.040841	0.628	K3	1.6367
# TNFAIP3	7	chr6:137867543-137868241	+	AD	0.52413	0.58963	-0.065504	0.684	K3	1.3803
for f in ${OUT_DIR}/*.diff.gz; do ct=$(basename "$f" .diff.gz); zcat "$f" | awk -v ct="$ct" '
       $1=="TNFAIP3" || $1=="ENSG00000118503" { print ct,$0 }' >> "$out"; done





