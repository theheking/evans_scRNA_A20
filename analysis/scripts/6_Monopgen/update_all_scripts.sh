#!/bin/bash

# Script to update all 1_runGermline_chr*.sh files to match the chr1 template

# Template file
template_file="$(cd "$(dirname "$0")" && pwd)/1_runGermline_chr1.sh"

# Read the template content
template_content=$(cat "$template_file")

# List of chromosome numbers (excluding 1 since it's our template)
chromosomes=(2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22)

for chr in "${chromosomes[@]}"; do
    target_file="$(cd "$(dirname "$0")" && pwd)/1_runGermline_chr${chr}.sh"
    echo "Updating $target_file..."
    
    # Replace chr1 with the current chromosome in the template
    updated_content=$(echo "$template_content" | sed "s/chr1/chr${chr}/g")
    
    # Write the updated content to the target file
    echo "$updated_content" > "$target_file"
    
    echo "Updated chr${chr} file"
done

echo "All files have been updated!"
