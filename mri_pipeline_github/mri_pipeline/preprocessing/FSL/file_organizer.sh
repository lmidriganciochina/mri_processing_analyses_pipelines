#!/bin/bash
## ------------------------------------------------------------------
## Setting up the project

# 1. this file will go into the directory with the zipped files, 
# 2. will unzip all the files ( that will give us subdirectories with subjects folders inside
# 3.  will go through the subdirectories and copy each subject's folder in the "orig_data_folder" - this folder will keep the original data unzipped, from here it can be copied and worked with in different folders. 
# 4. will go through each of the files in the subjects't directories and append .dcm to the end so that the software sees the files 


## -----------------------------------------------------------------
# SET UP ALL DIRECTORIES: 
 # declare a variable that holds the zipped directory 
export root_dir=//data/Ghana_MRI_Data_lmid
export zip_data_dir=//data/Ghana_MRI_Data_lmid/Ghana_MRI_DWI_DATA/new_data
echo "this is the zipped data directory ${zip_data_dir}" 
# create directory where unzipped files will be stored
mkdir -p ${root_dir}/Ghana_MRI_DWI_DATA/new_data_unzipped
 # declare a variable that holds the unzipped directory  
unzip_data_dir=${root_dir}/Ghana_MRI_DWI_DATA/new_data_unzipped
# create directory where the final subject folders will be storred
mkdir -p ${root_dir}/orig_data_dir_new
orig_data_dir=${root_dir}/orig_data_dir_new

# unziping the files in the directory 
# cd in the directory 
cd $zip_data_dir # change if needed 
files=*.zip # declare a variable that holds the type of files you are converting
#loop through folders and unzip all .zip files
for file in $files; do 
	unzip $file -d $unzip_data_dir 
done 


# moving all the files/folders in a directory to another
cd $unzip_data_dir 
for d in *; do
	echo "I am in folder ${d}" 
	for f in $d/*; do 
		echo "$f"
		cp -a $f $orig_data_dir/
	done 
done 


cd $orig_data_dir
# adding the extention to all the files in the directory
for d in *; do 
	echo "working on ${d}"
	for f in $d/*; do 
		echo "$f"
		mv "$f" "$f.dcm"; 
	done
done 

#############
# removing the no-reverse and abnormal scnas 
#cd $orig_data_dir
# adding the extention to all the files in the director
#rm -r 1986 1989 1998 2017 2086 2189 2225 2529 2659 2763


