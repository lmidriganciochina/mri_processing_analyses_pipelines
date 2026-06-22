#!/bin/bash 
echo "begin"




export root_data_folder=//data/Ghana_MRI_Data_lmid
export orig_data_dir=//data/Ghana_MRI_Data_lmid/orig_data_dir
mkdir -p $root_data_folder/Struct_FreeSurf

export SUBJECTS_DIR=$root_data_folder/Struct_FreeSurf

for sub in $orig_data_dir/*; do 
	echo "$sub"
	cp -a ${sub} $SUBJECTS_DIR/  # a will compy exactly all the file id as -d- do not chnage files +   -r for recursive
done 

##########################
# Starting the pre-processing with recon-all
cd $SUBJECTS_DIR
for sub in */; do 
	echo $sub
	i_file=$(find . -type f -name '*_TFE.dcm')
	recon-all -s ${sub} -i ${i_file} -all 
done 
