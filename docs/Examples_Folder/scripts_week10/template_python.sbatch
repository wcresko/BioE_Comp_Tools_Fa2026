#!/bin/bash
# template_python.sbatch - starter SLURM batch script for a Python analysis.
# The R version differs by two lines (see template_R.sbatch); here conda
# supplies Python plus the environment you built in Lecture 09. To use it:
#   1. swap my_analysis.py for your script, my_env for your environment
#   2. adjust the resource requests to what your job actually needs
#   3. submit from your project root:  sbatch template_python.sbatch
#   4. afterwards, check honesty with:  seff JOBID

#SBATCH --job-name=my_analysis      # Job name (what you'll see in squeue)
#SBATCH --partition=compute         # Partition (queue)
#SBATCH --account=your_pirg         # Your PIRG - who to bill
#SBATCH --output=output_%j.log      # Standard output (%j = job ID)
#SBATCH --error=error_%j.log        # Standard error
#SBATCH --time=04:00:00             # Time limit (HH:MM:SS)
#SBATCH --nodes=1                   # Number of nodes
#SBATCH --ntasks-per-node=1         # Tasks per node
#SBATCH --cpus-per-task=4           # CPUs per task
#SBATCH --mem=16G                   # Memory per node

# Stop at the first error, unset variable, or failed pipeline stage
set -euo pipefail

# A batch job starts with a clean shell - load software INSIDE the script:
# conda itself from the module system, then your recorded environment on top
module load miniconda3/20240410
conda activate my_env               # the environment you built in Lecture 09

# Run your program (identical to what you would type on your laptop)
python3 my_analysis.py
