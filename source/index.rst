Immune Dysregulation Associated with a Non-coding TNFAIP3 Splice-site Variant in Paediatric Evans Syndrome
============================================================================================================

.. attention::
   ***Under construction***

Abstract
--------

*Background*

Evans syndrome is a rare, severe autoimmune disorder associated with immune dysregulation, but its genetic and molecular mechanisms remain poorly understood. Although *TNFAIP3* variants are linked to autoimmunity, the contribution of non-coding variants remains unclear.

*Objective*

To investigate the genetic and immunological effects of a previously uncharacterised *TNFAIP3* splice acceptor variant (c.-15-2A>G) in a child with severe Evans syndrome.

*Methods*

Family-based genomic and immunological analyses were performed in a 4-year-old patient and relatives. Sanger sequencing, bioinformatic modelling and minigene assays assessed variant function. Family-matched single-cell RNA sequencing and flow cytometry characterised immune cell composition and function.

*Results*

The variant was identified in the proband, her mother and brother, although only the proband developed severe, treatment-refractory Evans syndrome. Minigene assays demonstrated low-level exon 2 skipping, while variant carrier cells showed alternative donor usage and reduced *TNFAIP3* expression, specifically in the proband. Single-cell analysis revealed altered immune cell populations, an interferon-dominated transcriptional state, reduced tumour necrosis factor-nuclear factor-κB programme activity in monocytes and an activated, cytotoxic CD8⁺ T-cell profile. Flow cytometry confirmed increased basal CD4⁺ T-cell activation markers.

*Conclusion*

These findings link a non-coding *TNFAIP3* variant to immune dysregulation in paediatric Evans syndrome, highlighting that disease may involve lineage-specific immune alterations rather than uniform nuclear factor-κB hyperactivation.

Analysis Pipeline Overview
--------------------------

All code is in the `GitHub repository <https://github.com/theheking/evans_scRNA_A20>`_ and archived on Zenodo.
``pipeline/`` goes from FASTQ to the processed count matrix (Cell Ranger, HTO demultiplexing, QC, Harmony
integration, SingleR and ScType annotation, RNA velocity). ``analysis/`` holds the downstream analyses and
figures. The sections below show each script and notebook. Samples are labelled with de-identified IDs only.

.. toctree::
   :maxdepth: 1
   :caption: Analysis Pipeline:

   data_processing_quantification
   cell_annotation_clustering
   regulatory_program_inference
   differential_and_neighbourhood_analysis
   targeted_locus_analysis
   code/rendered_reports
