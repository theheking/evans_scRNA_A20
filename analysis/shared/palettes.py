"""Shared figure colours (same values as analysis/shared/palettes.R)."""
FAMILY = {"Brother": "#FC8B9F", "Father": "#89B432", "Mother": "#645AA4",
          "Proband": "#31573F", "Proband Post SC": "#EE5A5A"}
SAMPLE_ID = dict(zip(["BROTHER", "FATHER", "MOTHER", "P1_preSCTx", "P1_postSCTx"], FAMILY.values()))
CARRIER = {"Non-carrier": "#cb78b1", "Carrier": "#2179b4", "Proband": "#31573F"}
PRESENTATION = {"None": CARRIER["Non-carrier"], "Moderate": CARRIER["Carrier"], "Severe": CARRIER["Proband"]}
CELLTYPE = {"B-cells": "#1f78b4", "CD4+ T-cells": "#80b643", "CD8+ T-cells": "#dbb03b",
            "Erythrocytes": "#33a9dc", "HSC": "#00c100", "Monocytes": "#82d7e2", "NK cells": "#c73558",
            "Eosinophils": "#de8a93", "DC": "#94e2e9", "Neutrophils": "#5dc1b4", "Macrophages": "#95dfc9"}
PATHWAY = {"NF-kB": "#DE8E51", "IFN-α": "#1C1831", "IFN-α Cytokine": "#1C1831", "IFN-γ": "#7B8BE1",
           "IL6/JAK-STAT3": "#4C5BC4", "TGF-β": "#AEB8F2", "Other Cytokines": "#7B8BE1", "Other": "#b3b3b3"}
STIM = {"Unstimulated": "black", "Stimulated": "#E8196E"}
MISSING = "#d9d9d9"


def colours_for(categories, palette):
    """List of colours for categories in order (e.g. for adata.uns['<key>_colors'])."""
    return [palette.get(c, MISSING) for c in categories]
