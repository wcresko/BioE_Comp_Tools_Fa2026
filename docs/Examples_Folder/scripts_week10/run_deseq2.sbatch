#!/bin/bash
#SBATCH --job-name=deseq2_stickle   # what you'll see in squeue
#SBATCH --account=bioe610           # the class PIRG - who to bill
#SBATCH --partition=compute         # the default CPU queue is plenty
#SBATCH --time=00:30:00             # it needs ~2 min; modest asks start sooner
#SBATCH --cpus-per-task=1           # 600 genes on one core: fine
#SBATCH --mem=8G                    # small data, small ask
#SBATCH --output=logs/deseq2_%j.out # everything the script prints
#SBATCH --error=logs/deseq2_%j.err  # everything that goes wrong

# Stop at the first error, unset variable, or failed pipeline stage
set -euo pipefail

# A batch job starts with a clean shell, so load software INSIDE the script:
# conda itself from the module system, then our recorded environment on top
# (built once with: conda env create -f environment_deseq2.yml)
module load miniconda3/20240410
conda activate deseq2

# Run from the project root so the relative paths below work
cd ~/comptools

# The only "science" line - identical to what you would type on your laptop
Rscript scripts/deseq2_stickle.R data/Stickle_RNAseq.tsv results
