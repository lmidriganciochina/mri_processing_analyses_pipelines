#!/bin/bash 
echo "begin"


export root_data_folder=//data/Ghana_MRI_Data_lmid
export orig_data_dir=//data/Ghana_MRI_Data_lmid/orig_data_dir_last
mkdir -p $root_data_folder/Analysis_with_TBSS_last
export Analysis_with_TBSS=$root_data_folder/Analysis_with_TBSS_last # this is where the data should reside

<<C 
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
# Converting the DCM to NIFTI ( I am using the for_each from the MRtrix software, so you need that installed
for_each * : dcm2nii -v n -d n -e n -f y -g y IN/DTI_opt_64_iso.dcm 
for_each * : dcm2nii  -v n -d n -e n -f y -g y IN/*_AP_A.dcm

################################################################################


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
 
 ############   CREATING AQUISITION PARAMS FILES   #################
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

############   MERGING THE TWO PHASES   #################

	#merge the the +/- phases ( one image of each A<<P and P<<A); one can use more if there is more available ( but you would have to add more lines to the datain.txt file.  
	[ -f mean_PA_AP.nii.gz ] ||\
		fslmerge -t mean_PA_AP.nii.gz mean_b0_PA.nii.gz mean_b0_AP.nii.gz
	echo "done with creating the average PA_AP image"
	date 	
	
	
############   TOPUP   #################
	# Iimain- the merged two files in both directions) 
	# config needs to be there - it is an executable script within FSL
	[ -f topup_PA_AP.nii.gz ] ||\
		topup --imain=mean_PA_AP.nii.gz --datain=datain.txt --config=b02b0.cnf --iout=topup_unwarped  --fout=topup_estfields --out=topup_PA_AP -v 
	echo "done with creating the topup step" 
	date 	
	  
     ###############    applying topup to the original images    ############
	[ -f dwi_corrected.nii.gz ] ||\
		applytopup --imain=$dwi_file --inindex=1 --datain=datain.txt --topup=topup_PA_AP --method=jac --out=dwi_corrected 
		

     ############   creating the index file   #################	
	# creating an index file ( the 65 is the number of volumes in your DWI data)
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
	# running eddy 	

############   EDDY   #################	
	[ -f eddy_warped_dwi.nii.gz ] ||\
		eddy --imain=$dwi_file --mask=bet_topup_unwarped_brain_mask --index=index.txt --acqp=datain.txt --bvecs=$bvec_file --bvals=$bval_file --fwhm=0 --repol --cnr_maps --topup=topup_PA_AP --flm=quadratic --out=eddy_warped_dwi
		
	echo "done with Eddy current correction"
	date 

############   EDDY QC (QUAD)   #################	
#### Creating a parameters file for the eddy_quad, the parameter file needs to contain exactly as many lines as unique values in the index file ( here I have only ones, hence I am removing the first line of the aquisition aparameters file, and just leaving the forst line)

	echo "0 1 0 0.04216"> datain1.txt;
		
	eddy_quad eddy_warped_dwi -idx index.txt -par datain1.txt -m bet_topup_unwarped_brain_mask -b $bval_file --verbose
	
	echo "done with eddy_QC"
	
	date
	
#This will result in the creation of a new folder, 
#called <eddy_output_basename>.qc. 
#This will contain the single subject QC report and database, 
#together with the slices included in the report stored as single image files.
	
done 	


####################################################################################
#######################################################################################
#############################################################################################
# the following code is for organizing all the files from the three different directories in one single 
# GHANA_TBSS directory; this is specific for our data folders and can be taken out, just make sure the paths are right to the folders....
cd $root_data_folder 
mkdir GHANA_TBSS

export GHANA_TBSS=//data/Ghana_MRI_Data_lmid/GHANA_TBSS

#FIRST FOLDER
cd Analysis_with_TBSS

for sub in ./*; do 
	echo "$sub"
	cp -a ${sub} $GHANA_TBSS  # a will copy exactly all the file id as -d- do not chnage files +   -r for recursive
done 

cd ..
# SECOND FOLDER 
cd Analysis_with_TBSS_new

for sub in ./*; do 
	echo "$sub"
	cp -a ${sub} $GHANA_TBSS  # a will copy exactly all the file id as -d- do not chnage files +   -r for recursive
done 
cd ..
# THIRD FOLDER 
cd Analysis_with_TBSS_last
for sub in ./*; do 
	echo "$sub"
	cp -a ${sub} $GHANA_TBSS  # a will copy exactly all the file id as -d- do not chnage files +   -r for recursive
done 

cd ..

############   EDDY QC (SQUAD)   #################

export GHANA_TBSS=//data/Ghana_MRI_Data_lmid/GHANA_TBSS
date 	
cd $root_data_folder
if [ ! -f GHANA_TBSS_IDs.txt ]; then 
	cd $GHANA_TBSS
ls -d * > ../GHANA_TBSS_IDs.txt
#-d stands for directory;  * - stands for all the folders within that directory
fi 

cd $root_data_folder

# Adding the '/eddy_warped_dwi.qc' at the end of each line in the subjects ID list 

sed 's/$/\/eddy_warped_dwi.qc/' GHANA_TBSS_IDs.txt  > GHANA_TBSS_QC.txt 
# Adding the '//data/Ghana_MRI_Data_lmid/' at the beginning of each line in the subjects ID list 
sed 's/^/\/\/data\/Ghana_MRI_Data_lmid\/GHANA_TBSS\//' GHANA_TBSS_QC.txt > GHANA_TBSS_QC_DIR.txt 

date 

cd $root_data_folder

rm -r squad 

eddy_squad GHANA_TBSS_QC_DIR.txt -u -g grouping.txt
date 

########################################

############  DTIFIT  #################

# Preparing to fit the Tensor to the data, we first need to append the names of the subject to the data files. 

date 	
export GHANA_TBSS=//data/Ghana_MRI_Data_lmid/GHANA_TBSS

cd $root_data_folder
rm GHANA_TBSS_IDs.txt
# creating a txt file with all the participatns' folder names
if [ ! -f GHANA_TBSS_IDs.txt ]; then 
	cd $GHANA_TBSS
ls -d * > ../GHANA_TBSS_IDs.txt
#-d stands for directory;  * - stands for all the folders within that directory
fi 

date 
 
#cat is a standard Unix utility that reads files sequentially, writing them to standard output
pwd 
cd ..

for sub_fold in `cat GHANA_TBSS_IDs.txt`; do 
	cd $GHANA_TBSS/$sub_fold
	DWIFile_cor=$(find -type f -name 'eddy_warped_dwi.eddy_outlier_free_data.nii.gz')
	echo " the new DWI file is $DWIFile_cor" 
	mask=$(find -type f -name 'bet_topup_unwarped_brain_mask.nii.gz')
	echo " the new mask file is $mask"   
	bval_file=$(find ./ -type f -name '*.bval')
	echo " the bval file is $bval_file" 
	bvec_file=$(find ./ -type f -name '*.bvec')
	echo " the bval file is $bvec_file" 
	
	echo $sub_fold
	dtifit --data=$DWIFile_cor --mask=$mask \
		--bvecs=$bvec_file --bvals=$bval_file --out=${sub_fold}_dtifit --verbose
done

#########################################
############   ADDING GROUPING PREFIXES   #################

#export GHANA_TBSS=//data/Ghana_MRI_Data_lmid/GHANA_TBSS

# I need a .txt file that contains all my Control group IDs and a .txt file with the patient groups (here I have a zero and a one group)


#RENAME
cd $root_data_folder 
for f in `cat grouping_zero_tbss.txt`; do 
	echo ${f} 
	cd $GHANA_TBSS/$f
	for file in *dtifit* ; do mv "$file" "ZERO_$file"; done;
	cd ..
done;

pwd 

cd $root_data_folder 

for o in `cat grouping_one_tbss.txt`; do 
	echo ${o} 
	cd $GHANA_TBSS/$o
	for file in *dtifit* ; do mv "$file" "ONE_$file"; done;
	cd ..	
done;  

##################################################

################## Removing a few participants due to motion ##################
date 	
export GHANA_TBSS=//data/Ghana_MRI_Data_lmid/GHANA_TBSS
cd $root_data_folder
mkdir -p DTI_excluded
cd $GHANA_TBSS
cp -a 3097 3213 3232 2283 2593 3129 3142 $root_data_folder/DTI_excluded
cd $GHANA_TBSS
rm -r 3097 3213 3232 2283 2593 3129 3142
####################################################

# move all FA files to perform TBSS

export GHANA_TBSS=//data/Ghana_MRI_Data_lmid/GHANA_TBSS

cd $GHANA_TBSS # the data 

mkdir -p mytbss # the folder with the analysis 

export mytbss=$GHANA_TBSS/mytbss 
		###### create new list of IDs (with excluded subjects)########
cd $root_data_folder
if [ ! -f GHANA_TBSS_IDs_stats.txt ]; then 
	cd $GHANA_TBSS
ls -d * > ../GHANA_TBSS_IDs_stats.txt
#-d stands for directory;  * - stands for all the folders within that directory
fi 		
		
	
		#####################################################
for sub_fold in `cat GHANA_TBSS_IDs_stats.txt `; do 	 
	cd $GHANA_TBSS/$sub_fold 
	cp *_FA.nii.gz ${mytbss}
	cd ..
done 
C
#############   Running TBSS  ON "FA" IMAGES   ############################### 

export GHANA_TBSS=//data/Ghana_MRI_Data_lmid/GHANA_TBSS
export mytbss=$GHANA_TBSS/mytbss 
cd $mytbss
	###### first step ######
#tbss_1_preproc *.nii.gz
	#viewing the results with firefox
#cd FA
#firefox slicedir/index.html 


	###### second step ######
# second step ( run this step from a directory above FA dir"

#cd ..
#tbss_2_reg -n # the -T will us the FMRIB58_FA_1mm image for nonlinear registration - recommended; however, 		 	# this is recommended for the recommended option if you need to generate a study-specific, 
		#for example if the subjects are all young children (and hence the adult-derived FMRIB58_FA 			target is inappropriate).


	###### third step ######
#tbss_3_postreg -S # # that will base the data on the mean FA of the study rather than an FSL provided 			template, this is the recommanded way to go. 


	#to view the images 


#cd stats
#fsleyes --neuroOrientation --standard1mm mean_FA  -cm red-yellow -dr 0.2 0.6 &

#fsleyes --neuroOrientation all_FA mean_FA_skeleton -cm green -dr .3 .7 
 
	###### fourth step ######
#cd ..

#tbss_4_prestats 0.3 # if noisy data, do 0.3 # also try 0.2 - this is the recommended ( I have ran 0.3, cause 0.2 included a bit too much GM) 

# to view it 
# 
#cd stats 
#fsleyes all_FA_skeletonised.nii.gz

################## 

########################### RUN STATS ##########################
# create the design 

#To check the file order: 
#cd FA
#imglob *_FA.*

# design_ttest2 design 113 106 # I have used the Test2Vest coomand for these steps
# ( number of subjects in each group) 

#randomize_parallel -i all_FA_skeletonised.nii.gz -o tbss -m mean_FA_skeleton_mask -d design.mat -t design.con -c 1.5 # this will be a cluster-forming t threshold of 1.5 - for very small data sets, not for real data. 
# ( randomize parallel for parallelisation of processes, if you have a SGE-capable computer/system). 
#In randomise the number of permutations to use is specified with the -n option. If this number is greater than or equal to the number of possible permutations, an exhaustive test is run. If it is less than the number of possible permutations a Conditional Monte Carlo permutation test is performed. The default is 5000, though if time permits, 10000 is recommended.

#Text2Vest full_design.txt full_design.mat 
#Text2Vest full_contrasts.txt full_design.con

#cd $mytbss
#cp full_design.mat ./stats
#cp full_design.con ./stats
  ###############  RUNNING THE BASIC MODEL (ONLY ITV INCLUDED) ################
#cd stats 

#randomise -i all_FA_skeletonised.nii.gz -o two_sample_t -m mean_FA_skeleton_mask -d design.mat -t design.con -n 10000 --T2

  ###############  RUNNING THE FULL MODEL (ITV, AGE, PUBERTY, EDUCATION, SEX, INCLUDED) ################


#randomise -i all_FA_skeletonised.nii.gz -o two_sample_t -m mean_FA_skeleton_mask -d full_design.mat -t full_design.con -n 10000 --T2

#in "real" datasets we would normally recommend using the --T2 option for TFCE instead of cluster-based thresholding
	# to view
# fslview $FSLDIR/data/standard/MNI152_T1_1mm mean_FA_skeleton -l Green -b 0.2,0.8 tbss_tstat1 -l Red-Yellow -b 3,6 tbss_tstat2 -l Blue-Lightblue -b 3,6
# the --T2 option is for the recommended TFCE (THreshold-FreeCluster Enhancement)



# to make a nicer figure 
####################  FILL IN Images - add the mutiple comparison correction ##############
# these images can be overlayed on a standard to see results
		######### BASIC MODEL ############# 
#tbss_fill two_sample_t_tfce_corrp_tstat1.nii.gz 0.949 mean_FA two_sample_t_tfce_corrp_tstat1_filled.nii.gz  # the threshold is 0.949 because it is 1-p, so this will show the significat voxels for p<0.05

#tbss_fill two_sample_t_tfce_corrp_tstat2.nii.gz 0.949 mean_FA two_sample_t_tfce_corrp_tstat2_filled.nii.gz 
		######### FULL MODEL ##########

#tbss_fill two_sample_t_tfce_corrp_tstat1.nii.gz 0.949 mean_FA two_sample_t_tfce_corrp_tstat1_filled.nii.gz 

#tbss_fill two_sample_t_tfce_corrp_tstat2.nii.gz 0.949 mean_FA two_sample_t_tfce_corrp_tstat2_filled.nii.gz 

# TO VIEW RESULTS: 
#fsleyes -std1mm mean_FA_skeleton -cm green -dr .3 .7 \
#two_sample_tstat1.nii.gz -cm red-yellow -dr 1.5 3 \
#two_sample_t_tfce_corrp_tstat1.nii.gz -cm blue-lightblue -dr 0.949 1 



###############   RUNNING NON_FA ANALYSES    ############################

	####### creating directories for MD ########
<<C
cd $mytbss
mkdir MD 

for sub in $GHANA_TBSS/*; do 
	cd $sub 
	echo "$sub"
	cp -a *MD.nii.gz $mytbss/MD  # a will copy exactly all the file id as -d- do not chnage files +   -r for recursive
	cd ..
done 

	
	######## Replace MD for FA  ########
cd $mytbss/MD
for f in *MD.nii.gz; do mv "$f" $(echo "$f" | sed 's/MD/FA/g'); done

	######## creating directories for AD ########
	

cd $mytbss
mkdir L1

for sub in $GHANA_TBSS/*; do 
	cd $sub 
	echo "$sub"
	cp -a *L1.nii.gz $mytbss/L1  # a will copy exactly all the file id as -d- do not chnage files +   -r for recursive
	cd ..
done 
	######## Replace MD for FA  ########
cd $mytbss/L1
for f in *L1.nii.gz; do mv "$f" $(echo "$f" | sed 's/L1/FA/g'); done



	########  creating directories for RD ########
#1. Calculating RD ( which is an average of the L2 and L3 (i.e., (L2+L3)/2 ) this can be done with fslmaths 

date 	
#export GHANA_TBSS=//data/Ghana_MRI_Data_lmid/GHANA_TBSS


cd $root_data_folder
for sub_fold in `cat GHANA_TBSS_IDs_stats.txt `; do 	 
	cd $GHANA_TBSS/$sub_fold 
	rm *RD.nii.gz
	L2=$(find ./ -type f -name '*L2.nii.gz') 
	L3=$(find ./ -type f -name '*L3.nii.gz') 
	echo "$sub_folder"
	echo "$L2"
	echo "$L3"
	fslmaths $L2 -add $L3 -div 2 ${sub_fold}_dtifit_RD.nii.gz
	
	cd .. 
done; 


#RENAME
cd $root_data_folder 
for f in `cat grouping_zero_tbss.txt`; do 
	echo ${f} 
	cd $GHANA_TBSS/$f
	for file in *RD.nii.gz ; do mv "$file" "ZERO_$file"; done;
	cd ..
done;

pwd 

cd $root_data_folder 

for o in `cat grouping_one_tbss.txt`; do 
	echo ${o} 
	cd $GHANA_TBSS/$o
	for file in *RD.nii.gz ; do mv "$file" "ONE_$file"; done;
	cd ..	
done;  

######


cd $mytbss
mkdir RD 

for sub in $GHANA_TBSS/*; do 
	cd $sub
	echo "$sub"
	cp -a *RD.nii.gz $mytbss/RD  # a will copy exactly all the file id as -d- do not chnage files +   -r for recursive
	cd ..
done;  

		######## Replace MD for FA  ########
cd $mytbss/RD		
for f in *RD.nii.gz; do mv "$f" $(echo "$f" | sed 's/RD/FA/g'); done


###########################################################

#################  STATS ON THE L1 (AD) ####################
cd $mytbss

tbss_non_FA L1



  ###############  RUNNING THE BASIC MODEL  (ONLY ITV INCLUDED) ################
cd stats 

randomise -i all_L1_skeletonised.nii.gz -o L1_two_sample_ -m mean_FA_skeleton_mask -d design.mat -t design.con -n 10000 --T2

  ###############  RUNNING THE FULL MODEL (ITV, AGE, PUBERTY, EDUCATION, SEX, INCLUDED) ################


randomise -i all_L1_skeletonised.nii.gz -o L1_two_sample_full -m mean_FA_skeleton_mask -d full_design.mat -t full_design.con -n 10000 --T2

C
##############################################################

#in "real" datasets we would normally recommend using the --T2 option for TFCE instead of cluster-based thresholding
cd stats
# to make a nicer figure 
####################  FILL IN Images - add the mutiple comparison correction ##############
# these images can be overlayed on a standard to see results
		######### BASIC MODEL #############
tbss_fill L1_two_sample__tfce_corrp_tstat1.nii.gz 0.949 mean_FA L1_two_sample__tfce_corrp_tstat1.nii.gz_filled  # the threshold is 0.949 because it is 1-p, so this will show the significat voxels for p<0.05

tbss_fill L1_two_sample__tfce_corrp_tstat2.nii.gz 0.949 mean_FA L1_two_sample__tfce_corrp_tstat2.nii.gz_filled
		######### FULL MODEL ###########
tbss_fill L1_two_sample_full_tfce_corrp_tstat1.nii.gz 0.949 mean_FA L1_two_sample_full_tfce_corrp_tstat1.nii.gz_filled  # the threshold is 0.949 because it is 1-p, so this will show the significat voxels for p<0.05

tbss_fill L1_two_sample_full_tfce_corrp_tstat2.nii.gz 0.949 mean_FA L1_two_sample_full_tfce_corrp_tstat2.nii.gz_filled

# TO VIEW RESULTS: 
#fsleyes -std1mm mean_FA_skeleton -cm green -dr .3 .7 \
#L1_two_sample_full_tstat1.nii.gz -cm red-yellow -dr 1.5 3 \
#L1_two_sample_full_tfce_corrp_tstat1.nii.gz -cm blue-lightblue -dr 0.949 1 &

#################  STATS ON THE MD (MD) ####################
cd $mytbss
#tbss_non_FA MD

 ###############  RUNNING THE BASIC MODEL  (ONLY ITV INCLUDED) ################

cd stats
randomise -i all_MD_skeletonised.nii.gz -o MD_two_sample_ -m mean_FA_skeleton_mask -d design.mat -t design.con -n 10000 --T2 -V

 ###############  RUNNING THE FULL MODEL (ITV, AGE, PUBERTY, EDUCATION, SEX, INCLUDED) ################
 
randomise -i all_MD_skeletonised.nii.gz -o MD_two_sample_full -m mean_FA_skeleton_mask -d full_design.mat -t full_design.con -n 10000 --T2 -V

####################  FILL IN Images - add the mutiple comparison correction ##############
# these images can be overlayed on a standard to see results
		######### BASIC MODEL #############
		
tbss_fill MD_two_sample__tfce_corrp_tstat1.nii.gz 0.949 mean_FA MD_two_sample__tfce_corrp_tstat1.nii.gz_filled  # the threshold is 0.949 because it is 1-p, so this will show the significat voxels for p<0.05

tbss_fill MD_two_sample__tfce_corrp_tstat2.nii.gz 0.949 mean_FA MD_two_sample__tfce_corrp_tstat2.nii.gz_filled 

		######### FULL MODEL ###########
tbss_fill MD_two_sample_full_tfce_corrp_tstat1.nii.gz 0.949 mean_FA MD_two_sample_full_tfce_corrp_tstat1.nii.gz_filled  # the threshold is 0.949 because it is 1-p, so this will show the significat voxels for p<0.05

tbss_fill MD_two_sample_full_tfce_corrp_tstat2.nii.gz 0.949 mean_FA MD_two_sample_full_tfce_corrp_tstat2.nii.gz_filled 

# TO VIEW RESULTS: 
#fsleyes -std1mm mean_FA_skeleton -cm green -dr .3 .7 \
#MD_two_sample_full_tstat1.nii.gz -cm red-yellow -dr 1.5 3 \
#MD_two_sample_full_tfce_corrp_tstat1.nii.gz -cm blue-lightblue -dr 0.949 1 &


#################  STATS ON THE RD (RD) ####################
cd $mytbss
#tbss_non_FA RD 

 ###############  RUNNING THE BASIC MODEL  (ONLY ITV INCLUDED) ################
cd stats

randomise -i all_RD_skeletonised.nii.gz -o RD_two_sample_ -m mean_FA_skeleton_mask -d design.mat -t design.con -n 10000 --T2 -V

 ###############  RUNNING THE FULL MODEL (ITV, AGE, PUBERTY, EDUCATION, SEX, INCLUDED) ################

randomise -i all_RD_skeletonised.nii.gz -o RD_two_sample_full -m mean_FA_skeleton_mask -d full_design.mat -t full_design.con -n 10000 --T2 -V

####################  FILL IN Images - add the mutiple comparison correction ##############
# these images can be overlayed on a standard to see results
		######### BASIC MODEL ############# 
tbss_fill RD_two_sample__tfce_corrp_tstat2.nii.gz 0.949 mean_FA RD_two_sample__tfce_corrp_tstat2.nii.gz_filled  # the threshold is 0.949 because it is 1-p, so this will show the significat voxels for p<0.05

tbss_fill RD_two_sample__tfce_corrp_tstat2.nii.gz 0.949 mean_FA RD_two_sample__tfce_corrp_tstat2.nii.gz_filled
		######### FULL MODEL ###########
tbss_fill RD_two_sample_full_tfce_corrp_tstat2.nii.gz 0.949 mean_FA RD_two_sample_full_tfce_corrp_tstat2.nii.gz_filled  # the threshold is 0.949 because it is 1-p, so this will show the significat voxels for p<0.05

tbss_fill RD_two_sample_full_tfce_corrp_tstat2.nii.gz 0.949 mean_FA RD_two_sample_full_tfce_corrp_tstat2.nii.gz_filled	

	
# TO VIEW RESULTS for non-corrected and corrected: 
#fsleyes -std1mm mean_FA_skeleton -cm green -dr .3 .7 \
#RD_two_sample_full_tstat1.nii.gz -cm red-yellow -dr 1.5 3 \
#RD_two_sample_full_tfce_corrp_tstat1.nii.gz -cm blue-lightblue -dr 0.949 1 &


###########################################################################################
###
###		A less stringent option to do correction is voxel correction, an older method
###	to run that, one needs to add the option -x instead of --T2





