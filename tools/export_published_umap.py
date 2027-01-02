#!/usr/bin/env python3
"""Write files/published_umap.tsv.gz: the Figure 2A UMAP coordinates, from the deposited processed matrix.

Usage: python3 tools/export_published_umap.py path/to/TNFAIP3_ES_scRNA_processed.h5ad
Needs numpy and h5py. The table is read by analysis/shared/published_umap.R.
"""
import gzip
import os
import sys

import h5py

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def column(obs, name):
    g = obs[name]
    text = lambda v: [x.decode() if isinstance(x, bytes) else str(x) for x in v]
    if isinstance(g, h5py.Group):
        cats = text(g["categories"][:])
        return [cats[i] for i in g["codes"][:]]
    return text(g[:])


if len(sys.argv) != 2:
    sys.exit(__doc__)
with h5py.File(sys.argv[1], "r") as f:
    xy = f["obsm"]["X_umap"][:, :2]
    obs = f["obs"]
    index = obs.attrs.get("_index", "_index")
    cells, sample = column(obs, index), column(obs, "sample_id")
out = os.path.join(ROOT, "files", "published_umap.tsv.gz")
with gzip.open(out, "wt") as o:
    o.write("cell_id\tsample_id\tumap_1\tumap_2\n")
    for c, s, (x, y) in zip(cells, sample, xy):
        o.write(f"{c}\t{s}\t{x:.6f}\t{y:.6f}\n")
print(f"Wrote files/published_umap.tsv.gz ({len(cells)} cells)")
