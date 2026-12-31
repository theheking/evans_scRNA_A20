# Paths used by the scripts in bash/. Copy to config.sh (git-ignored), edit, then:  source bash/config.sh
# With qsub, pass them on:  qsub -v PROJECT_DIR,SCRATCH_DIR,DATA_DIR,SHARED_DATA_DIR,PROJECT_DATA_DIR <script>
export PROJECT_DIR=/path/to/project            # Cell Ranger outputs, files/, out/
export SCRATCH_DIR=/path/to/scratch            # tools (bin/) and references (reference/)
export DATA_DIR=/path/to/references            # large references: 1000 Genomes panel, dbSNP, GENCODE/RefSeq FASTA
export SHARED_DATA_DIR=/path/to/shared         # Whippet genome index (genomes/)
export PROJECT_DATA_DIR=/path/to/persistent    # persistent project storage (temporary SAM bodies)
