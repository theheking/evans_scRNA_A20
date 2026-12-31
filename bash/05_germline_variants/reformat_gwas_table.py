import pandas as pd
original_file=pd.read_table("GCST90435806.tsv")
converted_file=pd.read_table("GCST90435806.hg38.bed",header=None)
converted_file.columns=["CHROM","POS_HG38","POS_HG38_2","ID"]
conserved_file_name="GCST90435806.hg38.info.tsv"
conserved_file=original_file.merge(converted_file)
original_file.shape
converted_file.shape
#get the number of unique 
original_file["ID"].nunique()
converted_file["ID"].nunique()
conserved_file["ID"].nunique()
conserved_file["AA"]=conserved_file["REF"]+conserved_file["ALT"]
columns_chrom=['CHROM', 'POS_HG38', 'ID',  'AA', 'REF', 'ALT', 'ac', 'af', 'num_cases',
       'num_controls', 'beta', 'sebeta', 'Tstat', 'pval', 'pval_SAIGE_NoSPA',
       'Is_Converged', 'varT', 'varTstar']
conserved_file[columns_chrom].to_csv(conserved_file_name, sep ="\t", index=False)
