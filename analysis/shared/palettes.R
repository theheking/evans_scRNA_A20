# Shared colours for every figure, so each value has one colour throughout the paper.
# R:      source("<repo>/analysis/shared/palettes.R")      Python: analysis/shared/palettes.py (same values)
# Values are taken from the main-figure UMAPs (Figure 2) and the cell-type palette of 2_clustering.Rmd.

# Family member (Figure 2A, S1D-E)
family_cols <- c("Brother"         = "#FC8B9F",
                 "Father"          = "#89B432",
                 "Mother"          = "#645AA4",
                 "Proband"         = "#31573F",
                 "Proband Post SC" = "#EE5A5A")
sample_id_cols <- setNames(unname(family_cols),
                           c("BROTHER", "FATHER", "MOTHER", "P1_preSCTx", "P1_postSCTx"))

# Carrier status (Figure 2A/C, 3G, 4A-B, S9C). Proband shares the family-member colour.
carrier_cols <- c("Non-carrier" = "#cb78b1",
                  "Carrier"     = "#2179b4",
                  "Proband"     = "#31573F")
# The Spectra analyses group samples by disease presentation, which maps onto carrier status:
# None = father + proband post-SCTx (non-carriers), Moderate = mother + brother (carriers), Severe = proband.
presentation_cols <- c("None"     = carrier_cols[["Non-carrier"]],
                       "Moderate" = carrier_cols[["Carrier"]],
                       "Severe"   = carrier_cols[["Proband"]])

# Main cell types (Blueprint/ENCODE main labels; Figure 2A, 3H, 4A, S2)
celltype_cols <- c("B-cells"      = "#1f78b4",
                   "CD4+ T-cells" = "#80b643",
                   "CD8+ T-cells" = "#dbb03b",
                   "Erythrocytes" = "#33a9dc",
                   "HSC"          = "#00c100",
                   "Monocytes"    = "#82d7e2",
                   "NK cells"     = "#c73558",
                   "Eosinophils"  = "#de8a93",
                   "DC"           = "#94e2e9",
                   "Neutrophils"  = "#5dc1b4",
                   "Macrophages"  = "#95dfc9")

# Fine cell types (ScType; Figure 2A bottom left)
sctype_cols <- c("CD8+ NKT-like cells"          = "#f25963",
                 "Classical Monocytes"          = "#e21d26",
                 "Memory B cells"               = "#f36d16",
                 "Memory CD4+ T cells"          = "#7daf29",
                 "Myeloid Dendritic cells"      = "#2e523b",
                 "Naive CD4+ T cells"           = "#3eb966",
                 "Naive CD8+ T cells"           = "#90d8bf",
                 "Natural killer  cells"        = "#4ac0db",
                 "Non-classical monocytes"      = "#57a6e0",
                 "Plasmacytoid Dendritic cells" = "#7c1a20",
                 "Platelets"                    = "#f9d905",
                 "Pre-B cells"                  = "#d350ae",
                 "Progenitor cells"             = "#7a1444")

# MSigDB Hallmark pathway groups (Figure 4E, S8B-C)
pathway_cols <- c("NF-kB"           = "#DE8E51",
                  "IFN-α"           = "#1C1831",
                  "IFN-α Cytokine"  = "#1C1831",
                  "IFN-γ"           = "#7B8BE1",
                  "IL6/JAK-STAT3"   = "#4C5BC4",
                  "TGF-β"           = "#AEB8F2",
                  "Other Cytokines" = "#7B8BE1",
                  "Other"           = "grey70")

# Stimulation (Figures 6-7; flow cytometry)
stim_cols <- c("Unstimulated" = "black", "Stimulated" = "#E8196E")

# Colours for any set of labels, grey for labels without an assigned colour.
cols_for <- function(labels, pal, missing = "#d9d9d9") {
  labels <- unique(as.character(labels[!is.na(labels)]))
  setNames(ifelse(labels %in% names(pal), pal[labels], missing), labels)
}
