#!/bin/bash 
echo "begin"


export root_data_folder=//data/Ghana_MRI_Data_lmid
export orig_data_dir=//data/Ghana_MRI_Data_lmid/orig_data_dir_new
mkdir -p $root_data_folder/Analysis_with_TBSS_new
export Analysis_with_TBSS=$root_data_folder/Analysis_with_TBSS_new

for sub in $orig_data_dir/*; do 
	echo "$sub"
	cp -a ${sub} $Analysis_with_TBSS/  # a will copy exactly all the file id as -d- do not chnage files +   -r for recursive
done 





# options -v for not converting the other images in the folder 
# -d for not includeing the date in the filename
# -e for not including the event scan in the filename 
# -g for gunzipping the file 
 
cd $Analysis_with_TBSS
# the IN is there to be substituted with each of the subject's directories. 
for_each * : dcm2nii -v n -d n -e n -f y -g y IN/DTI_opt_64_iso.dcm 
for_each * : dcm2nii  -v n -d n -e n -f y -g y IN/*_AP_A.dcm




cd $Analysis_with_TBSS
	
for sub_folder in $Analysis_with_TBSS/*; do 
	cd ${sub_folder}
	pwd
	dwi_file=$(find ./ -type f -name '*iso.nii.gz') 
	echo "this is the dwi file $dwi_file"
	dwi_rev_file=$(find ./ -type f -name '*A.nii.gz')
	bval_file=$(find ./ -type f -name '*.bval')
	echo " the bval file is $bval_file" 
	bvec_file=$(find ./ -type f -name '*.bvec')
	echo " the bval file is $bvec_file" 
 
	#echo "0 -1 0 0.07245" > datain.txt; # for the A>>P we have a -1 ; 
	# the third number is calculated with the info from the Protocol PDF 
	# the formula is:  "Echo Spacing*0.001*(EPI factor -1)= the third number 
	#echo "0 1 0 0.07245" >> datain.txt;

	echo "0 1 0 0.04216"> datain.txt; 
	echo "0 -1 0 0.04216">> datain.txt; 
	# extracting the first volume from the DWI file 
	fslroi $dwi_file mean_b0_PA 0 1
	# extracting the first volume from the reference P to A File ( there is only one in our data)
	mv $dwi_rev_file  mean_b0_AP.nii.gz
	#fslroi $dwi_rev_file mean_b0_AP 0 1   # if more than one image use this code
	echo "done with creating the mean images"


	#merge the the +/- phases ( one image of each A<<P and P<<A); one can use more if there is more available ( but you would have to add more lines to the datain.txt file.  
	[ -f mean_PA_AP.nii.gz ] ||\
		fslmerge -t mean_PA_AP.nii.gz mean_b0_PA.nii.gz mean_b0_AP.nii.gz
	echo "done with creating the average PA_AP image"
	date 	
	# Iimain- the merged two files in both directions) 
	# config needts to be there - it is an executable script within FSL
	[ -f topup_PA_AP.nii.gz ] ||\
		topup --imain=mean_PA_AP.nii.gz --datain=datain.txt --config=b02b0.cnf --iout=topup_unwarped  --fout=topup_estfields --out=topup_PA_AP -v 
	echo "done with creating the topup step" 
	date 	
	# APPLying topup to the original images 
#####################
	[ -f dwi_corrected.nii.gz ] ||\
		applytopup --imain=$dwi_file --inindex=1 --datain=datain.txt --topup=topup_PA_AP --method=jac --out=dwi_corrected 
		

#######################	
	
	# creating n index file ( the 70 is the number of slices in your DWI data)
	indx=""
		for ((i=1; i<=65; i+=1)); do indx="$indx 1"; 
		done
	echo $indx > index.txt
	#for i in {1..65}; do echo "1" >> index.txt; done

	# creating a mask that separates brain from non-brain with fslmaths that will be used in the brain extrastion
	[ -f topup_unwarp.nii.gz ] ||\
		fslmaths topup_unwarped -Tmean topup_unwarp

# we are extracting the brain from our data with the mask created above
	[ -f bet_topup_unwarped_brain.nii.gz ] ||\
		bet topup_unwarp bet_topup_unwarped_brain -m -f 0.2
		
	[ -f eddy_warped_dwi.nii.gz ] ||\
		eddy --imain=$dwi_file --mask=bet_topup_unwarped_brain_mask --index=index.txt --acqp=datain.txt --bvecs=$bvec_file --bvals=$bval_file --fwhm=0 --repol --topup=topup_PA_AP --flm=quadratic --out=eddy_warped_dwi
	
	echo "done with Eddy current correction"
	date 
	# Running eddy_quad to estimate movement parameters
	echo "${sub_folder}"
	eddy_quad eddy_warped_dwi -idx index.txt -par datain.txt -m bet_topup_unwarped_brain_mask -b $bval_file --verbose
	
	echo "done with eddy_QC"
	date 

#This will result in the creation of a new folder, 
#called <eddy_output_basename>.qc. 
#This will contain the single subject QC report and database, 
#together with the slices included in the report stored as single image files.
	DWIFile_cor=$(find -type f -name 'eddy_warped_dwi.eddy_outlier_free_data.nii.gz')
	echo " the new DWI file is $DWIFile_cor" 
	mask=$(find -type f -name 'bet_topup_unwarped_brain_mask.nii.gz')
	echo " the new mask file is $mask" 
	date 
done 	
	
	
# Preparing to fit the Tensor to the data, we first need to append the names of the subject to the data files. 
	
date 	
cd $Analysis_with_TBSS
if [ ! -f sub_folder_list_new.txt ]; then 
	cd $Analysis_with_TBSS
ls -d * > ../sub_folder_list_new.txt
#-d stands for directory;  * - stands for all the folders within that directory
fi 

date 
 
#cat is a standard Unix utility that reads files sequentially, writing them to standard output
pwd 
cd ..

for sub_fold in `cat sub_folder_list_new.txt`; do 
	cd $Analysis_with_TBSS/$sub_fold
	
	echo $sub_fold
	dtifit --data=$DWIFile_cor --mask=$mask \
		--bvecs=$bvec_file --bvals=$bval_file --out=${sub_fold}_dtifit --verbose
done




<<c


###################################################
# RENAME ALL FILES TO HAVE THE CONTROL vs PATIENT prefix 
#e.g. CON_   vs PAR_ 
# I need a .txt file that contains all my Control group IDs 

for sub_fold in `cat sub_folder_list.txt`; do 	
	echo ${sub_fold}
	for f in `cat CON.txt`; do 
		if $sub_fold==$f; then 
		cd $orig_data_dir/$sub_fold 
		find . -name "*.nii.gz" | rename -d 's/^/CON_/'
		else 
		cd $orig_data_dir/$sub_fold 
		find . -name "*.nii.gz" | rename -d 's/^/PAR_/'
		fi
	done
done 	

####################################################
# move all FA files to perform TBSS
cd $Analysis_with_TBSS
cd ..
mkdir -p mytbss
export mytbss=$root_data_folder/mytbss 

for sub_fold in `cat sub_folder_list.txt`; do 	
	cd $orig_data_dir/$sub_fold 
	cp *_FA.nii.gz ${mytbss}
done 


#Running TBSS 

cd $mytbss
# first step 

tbss_1_preproc *.nii.gz
#viewing the results with firefox
#cd FA
#firefox slicedir/index.html 
# second step ( run this step from a directory above FA dir
cd ..
tbss_2_reg -T # the -T will us the FMRIB58_FA_1mm image for nonlinear registration - recommended

tbss_3_postreg -S # # that will base the data on the mean FA of the study rather than an FSL provided template, this is the recommanded way to go. 


# to view the images 
#cd stats
#fsleyes --neuroOrientation --standard1mm mean_FA  -cm red-yellow -dr 0.2 0.6 &

#fsleyes --neuroOrientation all_FA mean_FA_skeleton -cm green -dr .3 .7 

cd ..

tbss_4_prestats 0.3 # if noisy data, do 0.3 

# to view it 
# 
#cd stats 
#fsleyes all_FA_skeletonised.nii.gz

################## 
#RUN STATS
# create the design 
# design_ttest2 design 14 15 ( number of subjects in each group) 

#randomize_parallel -i all_FA_skeletonised.nii.gz -o tbss -m mean_FA_skeleton_mask -d design.mat -t design.con -c 1.5 # this will be a cluster-forming t threshold of 1.5 - for very small data sets, not for real data. 
# ( randomize parallel for parallelisation of processes, if you have a SGE-capable computer/system). 
#In randomise the number of permutations to use is specified with the -n option. If this number is greater than or equal to the number of possible permutations, an exhaustive test is run. If it is less than the number of possible permutations a Conditional Monte Carlo permutation test is performed. The default is 5000, though if time permits, 10000 is recommended.

randomize_parallel -i all_FA_skeletonised.nii.gz -o TwoSampT -m mean_FA_skeleton_mask -d design.mat -t design.con --T2

#in "real" datasets we would normally recommend using the --T2 option for TFCE instead of cluster-based thresholding

# to make a nicer figure 
tbss_fill tbss_clustere_corrp_tstats2 0.949 mean_FA tbss_clustere_corrp_tstats2_filled  # the threshold is 0.949 because it is 1-p, so this will show the significat voxels for p<0.05

tbss_fill tbss_clustere_corrp_tstats1 0.949 mean_FA tbss_clustere_corrp_tstats1_filled

# TO VIEW RESULTS: 
#fsleyes -std1mm mean_FA_skeleton -cm green -dr .3 .7 \
#tbss_tstat1 -cm red-yellow -dr 1.5 3 \
#tbss_clustere_corrp_tstat1 -cm blue-lightblue -dr 0.949 1 &




###########################################################
#Doing V1 (Axial Diffusivity (These vectors along with dti_V1 define a local coordinate system for each voxel, so that V1 points along the PDD (principal diffusion direction). L1, L2 and L3 are the diffusivities along directions V1, V2 and V3, respectively. However, only V1 can be associated with the underlying fibre orientations, as shown by the colour maps before. V2 and V3 are simply perpendicular to this orientation, with V3 pointing towards the direction of lowest diffusivity on the plane perpendicular to V1.) 

# STEP 1. Rename all files 


#STEP II. 
#Run the full TBSS analysis (see all steps above) on your FA data.It is best to use FA images fo all the steps up to the analysis. 

#STEP III. Create a new directory called L2 (or any other name) in your TBSS analysis directory (the one that contains the existing origdata, FA and stats directories from the FA analysis). 


export mytbss=$root_data_folder/mytbss 
mkdir ${mytbss}/L1
export L1=$root_data_folder/mytbss/L1
 
for sub_fold in `cat sub_folder_list.txt`; do 	
	cd $orig_data_dir/$sub_fold 
	cp *_L1.nii.gz ${L1}
	cd ${L1}
	# to rename I may use two options: 
	# rename 's/FA/L1/' *.nii.gz  # for which I need to "apt install rename"
	# or 
	# for file in *.nii.gz ; do mv $file ${file//AF/L1} ; done
	
done 

cd ${mytbss}

tbss_non_FA L1
 
#RUN STATS
# create the design 
# design_ttest2 design 14 15 ( number of subjects in each group) 

#randomize_parallel -i all_FA_skeletonised.nii.gz -o tbss -m mean_FA_skeleton_mask -d design.mat -t design.con -c 1.5 # this will be a cluster-forming t threshold of 1.5 - for very small data sets, not for real data. 
# ( randomize parallel for parallelisation of processes, if you have a SGE-capable computer/system). 
#In randomise the number of permutations to use is specified with the -n option. If this number is greater than or equal to the number of possible permutations, an exhaustive test is run. If it is less than the number of possible permutations a Conditional Monte Carlo permutation test is performed. The default is 5000, though if time permits, 10000 is recommended.

# NOTE HERE THAT I NEED TO make sure the names of the files are the same as in tehse commands. 

randomize_parallel -i all_L1_skeletonised.nii.gz -o TwoSampT -m mean_FA_skeleton_mask -d design.mat -t design.con --T2

#in "real" datasets we would normally recommend using the --T2 option for TFCE instead of cluster-based thresholding

# to make a nicer figure 
tbss_fill tbss_clustere_corrp_tstats2 0.949 mean_L1 tbss_clustere_corrp_tstats2_filled  # the threshold is 0.949 because it is 1-p, so this will show the significat voxels for p<0.05

tbss_fill tbss_clustere_corrp_tstats1 0.949 mean_L1 tbss_clustere_corrp_tstats1_filled

# TO VIEW RESULTS: 
#fsleyes -std1mm mean_L1_skeleton -cm green -dr .3 .7 \
#tbss_tstat1 -cm red-yellow -dr 1.5 3 \
#tbss_clustere_corrp_tstat1 -cm blue-lightblue -dr 0.949 1 &

c


###############################################################
# Doing Mean Diffusivity Analysis






