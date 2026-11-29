#!/usr/bin/env Rscript
# deseq2_stickle.R - differential expression on the stickleback RNA-seq data
#
# Tests which of the 600 genes respond to the Microbiota treatment
# (mono-associated vs conventional), controlling for Genotype (A vs B),
# using DESeq2.
#
# Usage:
#   Rscript deseq2_stickle.R <counts.tsv> <output_dir>
#   Rscript deseq2_stickle.R data/Stickle_RNAseq.tsv results
#
# Writes into <output_dir>:
#   deseq2_microbiota_results.tsv - one row per gene, sorted by padj
#   deseq2_MA_plot.svg            - effect size vs. expression, DE genes in color
#
# Software: see environment_deseq2.yml (conda env create -f environment_deseq2.yml)

suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
  library(tibble)
  library(ggplot2)
  library(DESeq2)
})

# --- 0. Command-line arguments, checked before any work ----------------------
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2) {
  cat("Usage: Rscript deseq2_stickle.R <counts.tsv> <output_dir>\n")
  quit(status = 1)
}
input  <- args[1]
outdir <- args[2]
if (!file.exists(input)) {
  cat("Error: file", input, "not found\n")
  quit(status = 1)
}
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)

# --- 1. Read the data: one row per fish, genes in columns --------------------
cat("Reading", input, "\n")
raw <- read_tsv(input, show_col_types = FALSE)
cat("  ", nrow(raw), "fish,", sum(startsWith(names(raw), "Gene")), "genes\n")

# --- 2. Reshape for DESeq2: a genes x samples count matrix + sample table ----
# Our table is tidy (fish in rows); DESeq2 wants genes in ROWS and samples
# in COLUMNS, so select the count columns and transpose.
counts <- raw |>
  select(starts_with("Gene")) |>
  as.matrix() |>
  t()
colnames(counts) <- raw$Individual

# One row of metadata per fish, in the SAME order as the count columns.
coldata <- raw |>
  select(Individual, Genotype, Microbiota) |>
  mutate(across(c(Genotype, Microbiota), as.factor)) |>
  column_to_rownames("Individual")

stopifnot(identical(colnames(counts), rownames(coldata)))

# --- 3. Build the DESeq2 dataset with the statistical design -----------------
# ~ Genotype + Microbiota: estimate the Microbiota effect while
# CONTROLLING for Genotype. The design formula is the science.
dds <- DESeqDataSetFromMatrix(countData = counts,
                              colData   = coldata,
                              design    = ~ Genotype + Microbiota)

# --- 4. The whole DESeq2 machinery in one call -------------------------------
# size factors (depth normalization) -> dispersion estimation (shared
# across genes) -> negative-binomial GLM per gene -> Wald tests
cat("Running DESeq2...\n")
dds <- DESeq(dds)

# --- 5. Extract the microbiota contrast and save it --------------------------
# log2FoldChange > 0 means higher expression in mono-associated fish.
res <- results(dds, contrast = c("Microbiota", "mono", "conventional"))

res_tbl <- as_tibble(res, rownames = "gene") |>
  arrange(padj)

out_tsv <- file.path(outdir, "deseq2_microbiota_results.tsv")
write_tsv(res_tbl, out_tsv)
cat("Genes tested:", nrow(res_tbl),
    "| significant at padj < 0.05:", sum(res_tbl$padj < 0.05, na.rm = TRUE), "\n")
cat("Wrote", out_tsv, "\n")

# --- 6. MA plot: effect size vs. mean expression, saved as SVG ---------------
ma <- res_tbl |>
  filter(!is.na(padj)) |>
  ggplot(aes(x = baseMean, y = log2FoldChange,
             color = padj < 0.05)) +
  geom_point(size = 1.5, alpha = 0.7) +
  geom_hline(yintercept = 0, linetype = "dashed") +
  scale_x_log10() +
  scale_color_manual(values = c(`FALSE` = "grey60", `TRUE` = "firebrick"),
                     name = "padj < 0.05") +
  labs(x = "Mean normalized expression (log scale)",
       y = "log2 fold change (mono / conventional)",
       title = "Microbiota effect on gene expression") +
  theme_minimal(base_size = 13)

out_svg <- file.path(outdir, "deseq2_MA_plot.svg")
ggsave(out_svg, ma, width = 7, height = 5)
cat("Wrote", out_svg, "\n")
cat("Done.\n")
