"""Figure UMAP panels (family member, cell type, fine cell type) drawn from the processed matrix.

Uses the UMAP coordinates stored in TNFAIP3_ES_scRNA_processed.h5ad (obsm/X_umap), i.e. the embedding
shown in the paper, with the colours of pipeline/02_clustering.Rmd (pal3 for family member,
c(pal1, pal2) for cell types, levels in alphabetical order as in Seurat::DimPlot).

Usage: python3 fig_umap.py [path/to/TNFAIP3_ES_scRNA_processed.h5ad] [output_prefix]
Needs only numpy, h5py and matplotlib.
"""
import os
import sys

import h5py
import matplotlib
import numpy as np

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
H5AD = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "results/processed/TNFAIP3_ES_scRNA_processed.h5ad")
OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "results/figures/fig_umap")

PAL1 = ["#1f78b4", "#80b643", "#dbb03b", "#33a9dc", "#00c100", "#82d7e2", "#c73558", "#de8a93", "#94e2e9",
        "#5dc1b4", "#95dfc9", "#bca3ec", "#f9b1c0", "#e2b1a2", "#ea6996", "#ddc15e", "#b3735a"]
PAL2 = ["#1f78b4", "#33a02c", "#ff7f00", "#6a3d9a", "#e31a1c", "#a6cee3", "#b2df8a", "#fdbf6f", "#cab2d6",
        "#fb9a99", "#ffff99", "#8dd3c7", "#d9d9d9", "#f781bf", "#999999", "#bc80bd", "#ccebc5"]
# Family member, in the figure's order and colours
FAMILY = {"BROTHER": ("Brother", "#FC8B9F"), "FATHER": ("Father", "#89B432"), "MOTHER": ("Mother", "#645AA4"),
          "P1_preSCTx": ("Proband", "#31573F"), "P1_postSCTx": ("Proband Post SCTx", "#EE5A5A")}


def read_obs_column(obs, name):
    """Read one obs column from an .h5ad (current AnnData or older SeuratDisk encoding)."""
    g = obs[name]
    if isinstance(g, h5py.Group):                                   # categorical (AnnData >= 0.7)
        cats = [c.decode() if isinstance(c, bytes) else c for c in g["categories"][:]]
        codes = g["codes"][:]
    elif "__categories" in obs and name in obs["__categories"]:      # SeuratDisk
        cats = [c.decode() if isinstance(c, bytes) else c for c in obs["__categories"][name][:]]
        codes = g[:]
    else:
        v = g[:]
        return np.array([x.decode() if isinstance(x, bytes) else x for x in v], dtype=object)
    out = np.array(cats + [None], dtype=object)[np.where(codes < 0, len(cats), codes)]
    return out


def panel(ax, xy, labels, levels, colours, title, display=None):
    """Draw cells in object order (as Seurat::DimPlot does), so later cells sit on top."""
    display = display or {}
    cmap = dict(zip(levels, colours))
    keep = np.array([l in cmap for l in labels])
    ax.scatter(xy[keep, 0], xy[keep, 1], s=0.6, c=[cmap[l] for l in labels[keep]], linewidths=0, rasterized=True)
    for lev in levels:                                     # legend entries only for levels present
        if (labels == lev).any():
            ax.scatter([], [], s=30, c=cmap[lev], label=display.get(lev, lev))
    ax.set_title(title, loc="left", fontsize=12)
    ax.legend(fontsize=8, frameon=False, loc="upper left", bbox_to_anchor=(1.0, 1.0))
    ax.set_xticks([]); ax.set_yticks([])
    ax.set_xlabel("UMAP-1"); ax.set_ylabel("UMAP-2")
    for s in ("top", "right"):
        ax.spines[s].set_visible(False)


def main():
    with h5py.File(H5AD, "r") as f:
        xy = f["obsm"]["X_umap"][:, :2]
        obs = f["obs"]
        sample = read_obs_column(obs, "sample_id")
        main_lab = read_obs_column(obs, "blueprint_labels")
        fine_lab = read_obs_column(obs, "blueprintfine_labels")

    pal = PAL1 + PAL2
    fam_levels = list(FAMILY)
    main_levels = sorted(set(main_lab) - {None})
    fine_levels = sorted(set(fine_lab) - {None})

    fig, axes = plt.subplots(3, 1, figsize=(7, 17))
    panel(axes[0], xy, sample, fam_levels, [FAMILY[k][1] for k in fam_levels], "Family Member",
          {k: v[0] for k, v in FAMILY.items()})
    panel(axes[1], xy, main_lab, main_levels, pal[:len(main_levels)], "CellType Assignment")
    panel(axes[2], xy, fine_lab, fine_levels, pal[:len(fine_levels)], "CellType Assignment Fine")
    plt.tight_layout()
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    for ext in ("pdf", "png"):
        fig.savefig(f"{OUT}.{ext}", dpi=300 if ext == "png" else None, bbox_inches="tight")
    print(f"Wrote {OUT}.pdf and {OUT}.png ({xy.shape[0]} cells)")


if __name__ == "__main__":
    main()
