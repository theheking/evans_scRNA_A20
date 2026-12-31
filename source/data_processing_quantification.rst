.. _data_processing_quantification:

Data Processing Quantification
===================================================

Processing from FASTQ to the processed count matrix and RNA-velocity object, plus the BAM merging and
pseudobulk splitting used by the splicing analyses.

The processing pipeline is in the ``pipeline/`` folder of the
`GitHub repository <https://github.com/theheking/evans_scRNA_A20/tree/main/pipeline>`_.

.. list-table::
   :header-rows: 1

   * - Step
     - File
     - Output
   * - 00
     - ``00_cellranger.sh``
     - Per-capture count matrices (Cell Ranger 8.0.0, Ensembl GRCh38 release 77)
   * - 00b
     - ``00b_velocyto.sh``
     - Spliced/unspliced loom files
   * - 01
     - ``01_demultiplexing.Rmd``
     - HTO-demultiplexed cells with de-identified sample IDs
   * - 02
     - ``02_clustering.Rmd``
     - QC, Harmony integration, clustering, SingleR labels
   * - 03
     - ``03_celltype_confirmation.Rmd``
     - ScType labels
   * - 04
     - ``04_export_processed.Rmd``
     - ``TNFAIP3_ES_scRNA_processed.h5ad``
   * - 05
     - ``05_velocity.ipynb``
     - ``TNFAIP3_ES_scRNA_velocity.h5ad``

.. toctree::
   :maxdepth: 1
   :glob:

   code/data_processing_quantification/*
