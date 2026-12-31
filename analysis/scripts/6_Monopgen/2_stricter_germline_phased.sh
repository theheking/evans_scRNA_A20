#!/bin/bash
#PBS -q normal
#PBS -P <project>
#PBS -l storage=<storage>
#PBS -l ncpus=5
#PBS -l mem=100GB
#PBS -l jobfs=40GB
#PBS -l walltime=48:00:00
#PBS -m be
#PBS -j oe

# ---- Paths (set these for your system) ----
: "${PROJECT_DIR:?Set PROJECT_DIR to the project folder (Cell Ranger outputs, files/, out/)}"
: "${SCRATCH_DIR:?Set SCRATCH_DIR to the folder with tools (bin/) and references (reference/)}"
: "${DATA_DIR:?Set DATA_DIR to the folder with large references (reference/)}"



module load samtools
module load bcftools
module load htslib

cd ${PROJECT_DIR}/


WD="${PROJECT_DIR}/out/germline/"
REF_FA="${DATA_DIR}/reference/GRCh38-GENCODEv44_build/Homo_sapiens.GRCh38.dna.primary_assembly.fa.modified"



# 2) Beagle: phase directly from GLs (keep genotype probabilities), let it iterate
java -Xmx120g -jar ${SCRATCH_DIR}/bin/Monopogen/apps/beagle.27Jul16.86a.jar \
  gl=out/germline/chr1.gl.vcf.gz \
  ref=${DATA_DIR}/reference/1000genomes/1000G_2504_high_coverage/20201028_3202_phased/CCDG_14151_B01_GRM_WGS_2020-08-05_chr1.filtered.shapeit2-duohmm-phased.vcf.gz \
  chrom=chr1 \
  out=out/germline/chr1.phased \
  impute=false gprobs=true modelscale=2 nthreads=24 niterations=10

tabix -f -p vcf out/germline/chr1.phased.vcf.gz

#concat all the filtered phased vcf files
bcftools concat -Oz -o concat.phased.vcf.gz chr1.phased.vcf.gz chr10.phased.vcf.gz \
chr11.phased.vcf.gz chr12.phased.vcf.gz chr13.phased.vcf.gz chr14.phased.vcf.gz \
chr15.phased.vcf.gz chr16.phased.vcf.gz chr17.phased.vcf.gz chr18.phased.vcf.gz \
chr19.phased.vcf.gz chr2.phased.vcf.gz chr20.phased.vcf.gz chr21.phased.vcf.gz \
chr22.phased.vcf.gz chr3.phased.vcf.gz chr4.phased.vcf.gz chr5.phased.vcf.gz \
chr6.phased.vcf.gz chr7.phased.vcf.gz chr8.phased.vcf.gz chr9.phased.vcf.gz



# Quartet sample names (exactly as in your VCF header; order will be coerced)
PROB="possorted_genome_bam"          # proband
DAD="FATHER.sortedByCoord.out"         # father
MUM="MOTHER.sortedByCoord.out"         # mother
BRO="BROTHER.sortedByCoord.out"         # brother
# P1_postSCTx is intentionally ignored for uniqueness

cd "$WD"
[[ -s "$REF_FA" ]] || { echo "ERROR: REF_FA not found: $REF_FA" >&2; exit 1; }

vcf="concat.phased.vcf.gz"
out="concat.phased.filtered.vcf.gz"

# Index input if needed
tabix -f -p vcf "$vcf"

echo "==[ sanity: formats present ]=="
bcftools view -h "$vcf" | grep -E 'FORMAT=<ID=(GT|GP)' || echo "NOTE: Could not confirm GT/GP in header; proceeding."

# ---------------- 1) Subset to quartet (enforce order) ----------------
echo "==[ Step 1: subset quartet ]=="
bcftools view -s "${PROB},${DAD},${MUM},${BRO}" -Oz -o step1.quartet.vcf.gz "$vcf"
tabix -f -p vcf step1.quartet.vcf.gz
echo -n "step1 count: "; bcftools view -H step1.quartet.vcf.gz | wc -l

# ---------------- 2) Normalize & split to biallelic -------------------
echo "==[ Step 2: normalize & split ]=="
bcftools norm -f "$REF_FA" -m -both step1.quartet.vcf.gz -Oz -o step2.split.vcf.gz
tabix -f -p vcf step2.split.vcf.gz
echo -n "step2 count: "; bcftools view -H step2.split.vcf.gz | wc -l

# ---------------- 3) Keep biallelic SNPs only -------------------------
echo "==[ Step 3: keep SNPs ]=="
bcftools view -m2 -M2 -v snps step2.split.vcf.gz -Oz -o step3.snps.vcf.gz
tabix -f -p vcf step3.snps.vcf.gz
echo -n "step3 count (SNPs): "; bcftools view -H step3.snps.vcf.gz | wc -l

# ---------------- 4) Mask low-confidence genotypes by GP --------------
# Any sample with MAX(GP) < 0.999 is set to missing (“./.”)
echo "==[ Step 4: mask low-GP genotypes ]=="
bcftools +setGT step3.snps.vcf.gz \
  -Oz -o step4.masked.vcf.gz \
  -- -t q -n . -i 'MAX(FMT/GP)<0.999'
tabix -f -p vcf step4.masked.vcf.gz
# (If it prints “Filled 0 alleles”, that’s fine—continue.)

# Quick peek
bcftools query -f '%CHROM:%POS  [%SAMPLE=%GT|%GP ]\n' \
  -s "$PROB","$DAD","$MUM","$BRO" step4.masked.vcf.gz | head || true

# ---------------- 5) Require all four callable ------------------------
echo "==[ Step 5: require all four callable (no ./.) ]=="
bcftools view -i 'N_MISSING=0' step4.masked.vcf.gz -Oz -o step5.callable4.vcf.gz
tabix -f -p vcf step5.callable4.vcf.gz
echo -n "step5 count (4 callable): "; bcftools view -H step5.callable4.vcf.gz | wc -l

# ---------------- 6) Proband non-ref; relatives hom-ref ---------------
# Unphase first so comparisons are simple (0/0,0/1,1/1 only)
echo "==[ Step 6: proband non-ref; relatives 0/0 ]=="
bcftools +setGT step5.callable4.vcf.gz -Ou -- -t a -n u \
| bcftools view -i 'GT[0]!="0/0" && GT[1]=="0/0" && GT[2]=="0/0" && GT[3]=="0/0"' \
  -Oz -o step6.unique_byGT.vcf.gz
tabix -f -p vcf step6.unique_byGT.vcf.gz
echo -n "step6 count (unique by GT): "; bcftools view -H step6.unique_byGT.vcf.gz | wc -l

# ---------------- 7) STRICT de-novo pattern ---------------------------
# Keep only: PASS, AN==8, AC==1 (exactly one ALT across quartet), proband 0/1
echo "==[ Step 7: strict de-novo (child 0/1; others 0/0; AC=1; AN=8; PASS) ]=="
bcftools view -i 'FILTER="PASS" && AN==8 && AC==1 && GT[0]=="0/1" && GT[1]=="0/0" && GT[2]=="0/0" && GT[3]=="0/0"' \
  step6.unique_byGT.vcf.gz -Oz -o "$out"
tabix -f -p vcf "$out"
echo -n "FINAL count: "; bcftools view -H "$out" | wc -l

# ------------- Optional quick inspection ------------------------------
echo "==[ Peek first few calls (GTs) ]=="
bcftools query -f '%CHROM:%POS %REF>%ALT  [%SAMPLE=%GT ]\n' "$out" | head


# 0) Paths (edit these)
VCF_IN="${PROJECT_DIR}/out/germline/concat.phased.filtered.vcf.gz"
VCF_OUT="${PROJECT_DIR}/out/germline/concat.phased.filtered.plus1.vcf.gz"
TMP_DIR="$(mktemp -d)"
SNP_VCF="$TMP_DIR/one_snp.vcf"
SNP_VCFGZ="$SNP_VCF.gz"

# 1) Define the SNP you want to add (EDIT THESE 5 VARS)
CHR="chr6"
POS="137871211"
REF="A"
ALT="G"
ID="."        # or rsID if you have one, e.g., "rs123"

# 2) Extract header (we'll reuse contigs/INFO/FORMAT so schemas match)
bcftools view -h "$VCF_IN" > "$TMP_DIR/header.vcf"

# 3) Build a one-record VCF that matches your FORMAT and samples
#    - INFO fields kept minimal, valid, and consistent with your header.
#    - AR2/DR2 are set to 0.99/0.99 (arbitrary but reasonable); AF=0.125 (1/8 alleles), AC=1, AN=8.
#    - FORMAT is GT:DS:GP
#      For het sample: GT=0/1, DS=1, GP=0,1,0
#      For homo-ref:   GT=0/0, DS=0, GP=1,0,0
cat "$TMP_DIR/header.vcf" > "$SNP_VCF"
echo -e "${CHR}\t${POS}\t${ID}\t${REF}\t${ALT}\t.\tPASS\tAR2=0.99;DR2=0.99;AF=0.125;AC=1;AN=8\tGT:DS:GP\t0/1:1:0,1,0\t0/0:0:1,0,0\t0/0:0:1,0,0\t0/0:0:1,0,0" >> "$SNP_VCF"

# 4) bgzip & index the one-record VCF
bgzip -c "$SNP_VCF" > "$SNP_VCFGZ"
tabix -f "$SNP_VCFGZ"

# 5) Concatenate and keep coordinates sorted
#    (concat handles non-overlapping sites; then sort guarantees genome order)
bcftools concat -a -Oz -o "$TMP_DIR/concat.tmp.vcf.gz" "$VCF_IN" "$SNP_VCFGZ"
bcftools sort "$TMP_DIR/concat.tmp.vcf.gz" -Oz -o "$VCF_OUT"
bcftools index -f "$VCF_OUT"

# 6) (Optional) sanity check the new site
bcftools view -r "${CHR}:${POS}-${POS}" "$VCF_OUT" 