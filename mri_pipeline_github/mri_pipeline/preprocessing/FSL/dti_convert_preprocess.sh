#!/bin/bash
## ------------------------------------------------------------------
## Setting up the project
## ------------------------------------------------------------------

### note that my S1 mono is acuired in a different order ; Also S2 may be L>>R rather than A>>P 

# setting up my directories 
############################
#
#CHnage Subject number and subject identifier at smoothing(last pieces of code) 
#Need to do 8 and 10 they saved with different names amd 13
#
<<COMMENT
echo "begin"
export cr=/mnt/f/fMRI_DATA_Directory/scans/multi

echo "i am printing  cr $cr" 
##set src = ${cr}/S2;
##echo $src
export SRoot=${cr}/S2
echo "i am printing SRoot $SRoot"
#export dcm=${SRoot}/Funct;
## change the dcm into funct after the program works
echo "I am printing  dcm $dcm"
export nii=${SRoot}/DTI

export newDir=${SRoot}/DTI_nii/DTI_Struct
#####################################################

#Making a directory and importing the files to nii

mkdir -p ${nii}/DTI_processed; 
cd $nii/DTI_processed; 

# Converting both phases to nifti

#dcm2nii <options> <sourcenames>

dcm2niix -c y -z y -o ${nii}/DTI_processed  ${nii}/*nki_soft_mb2_b1000_67dir_P__A
dcm2niix -c y -z y -o ${nii}/DTI_processed  ${nii}/*nki_soft_mb2_b1000_67dir_reverse_A__P
 

#######################################################################
#using topup from fsl 

bfcfile=$(find ${newDir}/ -type f -name '*bet.bfc.nii.gz')
echo "bfc file is $bfcfile"
DWIfile=$(find ${nii}/DTI_processed/  -type f -name '*_9.nii.gz')
echo " DWIfile is $DWIfile"
BVECfile=$(find ${nii}/DTI_processed/  -type f -name '*_9.bvec')
echo "BVECfile is $BVECfile"
BVALfile=$(find ${nii}/DTI_processed/ -type f -name '*_9.bval')
echo "BVALfile is $BVALfile"

refvol_P_A=$(find ${nii}/DTI_processed/ -type f -name '*_14.nii.gz')
echo "refvolPA file is $refvol_P_A"

mkdir -p topup;
pushd topup;
echo "created dir to topup"
pwd

## write the txt file that will tell the commands what is the phase encoding direction of the two volumes we will merge to perform topup
rm -f datain.txt; 

#echo "0 -1 0 0.07245" > datain.txt; # for the A>>P we have a -1 ; 
# the third number is calculated with the info from the Protocol PDF 
# the formula is:  "Echo Spacing*0.001*(EPI factor -1)= the third number 
#echo "0 1 0 0.07245" >> datain.txt;

echo "-1 0 0 0 .07245"> datain.txt; 
echo "1 0 0 0.07245">> datain.txt; 
### 
# extracting the first volume from the DWI file 
fslroi $DWIfile refvol 0 1
# extracting the first volume from the reference P to A File ( there is 6 in my data) 
fslroi $refvol_P_A refvolPA 0 1



 
#merge the the +/- phases ( one image of each A<<P and P<<A) 
[ -f sedat.nii.gz ] ||\
	 fslmerge -t sedat.nii.gz refvol.nii.gz refvolPA.nii.gz

# Iimain- the merged two files in both directions) 
# config needts to be there 
[ -f topup_AP_PA.nii.gz ] ||\
	 topup --imain=sedat.nii.gz --datain=datain.txt --config=b02b0.cnf \
	 --iout=topup_unwarped  --fout=topup_estfields --out=topup_AP_PA -v 

# creating a mask that separates brain from non-brain with fslmaths that will be used in the brain extrastion
[ -f topup_unwarped.nii.gz ] ||\
	fslmaths topup_unwarped -Tmean topup_unwarped

# we are extracting the brain from our data with the mask created above
[ -f bet_topup_unwarped_brain.nii.gz ] ||\
	bet topup_unwarped bet_topup_unwarped_brain -m


# creating n index file ( the 68 is the number of volumes in your DWI data)
indx=""
for ((i=1; i<=68; i+=1)); do indx="$indx 1"; done
echo $indx > index.txt


#running eddy correction to the data ( this will give us a parameter file estimate that and correct for motion also) 
################
[ -f eddy_warped_dwi.nii.gz ] ||\
	eddy --imain=$DWIfile --mask=bet_topup_unwarped_brain_mask --index=index.txt --acqp=datain.txt --bvecs=$BVECfile --bvals=$BVALfile\
	--fwhm=0 --repol --topup=topup_AP_PA --flm=quadratic --out=eddy_warped_dwi


DWIFile_cor=$(find ${nii}/DTI_processed/topup/ -type f -name 'eddy_warped_dwi.eddy_outlier_free_data.nii.gz')
Mask=$(find ${nii}/DTI_processed/topup/ -type f -name 'bet_topup_unwarped_brain_mask.nii.gz')

##############################################################################################################
# Fitting the tensors to the DTI data 
# it will create the FA Maps (
#I am manually puting the number of the subject here)  
[ -f 2multi_dti.nii.gz ] ||\
	dtifit --data=$DWIFile_cor --mask=bet_topup_unwarped_brain_mask \
  --bvecs=$BVECfile --bvals=$BVALfile --out=2multi_dti


mkdir -p /mnt/f/fMRI_DATA_Directory/scans/tbss;

cp *dti_FA.nii.gz /mnt/f/fMRI_DATA_Directory/scans/tbss; 

COMMENT
################################################
############################################

#cd /mnt/f/fMRI_DATA_Directory/scans/new_tbss;
#cd /mnt/f/fMRI_DATA_Directory/scans/2sample_ttest; 

# first tbss- run it from your directory where all the FA data is ( this will contain the FA ( sfter running tbss1; the stats, etc) 
#tbss_1_preproc *.nii.gz # this will take all the files that we copied into the tbss directory 

# open -a chrome slicedir/index.html

#$FSLDIR/bin/tbss_2_reg -T #( run it a directory above FA folder)


# cp precomputed_registration/* FA ( if not running) 
#$FSLDIR/bin/tbss_3_postreg -S # that will base the data on the mean FA of the study rather than an FSL provided template, this i sthe recommanded way to go. 

# after running tbss3 

#fsleyes $FSLDIR/data/standard/MNI152_T1_1mm /mnt/f/fMRI_DATA_Directory/scans/tbss/stats/mean_FA -l Red-Yellow

#fslview all_FA mean_FA_skeleton -l Green -b 0.2,.6

#tbss_4_prestats 0.2

# you then specify the model by going into your directory and typing 'Glm' a gui opens and you can setuo your model 

cd /mnt/f/fMRI_DATA_Directory/scans/2sample_ttest/stats; 

#design_ttest2 design 14 15 


#randomise -i all_FA_skeletonised.nii.gz -o tbss -m mean_FA_skeleton_mask -d design.mat -t design.con -c 1.5
# runnin g a 2samplettest: 

#randomise -i all_FA_skeletonised.nii.gz -o TwoSampT -d design.mat -t design.con -m mean_FA_skeleton_mask  -v 5 -x 

#$FSLDIR/bin/tbss_fill tbss_clustere_corrp_tstat2 0.949 mean_FA tbss_clustere_corrp_tstat2_filled

#$FSLDIR/bin/tbss_fill tbss_clustere_corrp_tstat1 0.949 mean_FA tbss_clustere_corrp_tstat1_filled
###############################################################################
###############################################################################

