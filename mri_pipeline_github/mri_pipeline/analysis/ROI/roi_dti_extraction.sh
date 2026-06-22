#!/bin/bash
## ------------------------------------------------------------------
## Setting up the project
## ------------------------------------------------------------------

### note that my S1 mono is acuired in a different order ; Also S2 may be L>>R rather than A>>P 

# setting up my directories 
############################
export dt=/mnt/f/fMRI_DATA_Directory/scans/fiber_tracts; 

L_IFOF=$(find ${dt} -type f -name 'IFOF_L.nii.gz')
R_IFOF=$(find ${dt} -type f -name 'IFOF_R.nii.gz')
L_ILF=$(find ${dt} -type f -name 'ILF_L.nii.gz')
R_ILF=$(find ${dt} -type f -name 'ILF_R.nii.gz')
L_SLF=$(find ${dt} -type f -name 'SLF_L.nii.gz')
R_SLF=$(find ${dt} -type f -name 'SLF_R.nii.gz')
L_tempSLF=$(find ${dt} -type f -name 'SLF_temp_L.nii.gz')
R_temp_SLF=$(find ${dt} -type f -name 'SLF_temp_R.nii.gz')
L_UF=$(find ${dt} -type f -name 'UF_L.nii.gz')
R_UF=$(find ${dt} -type f -name 'UF_R.nii.gz')
CC_body=$(find ${dt} -type f -name 'jhu-labels_label_Body of corpus callosum.nii.gz')
CC_Splenium=$(find ${dt} -type f -name 'jhu-labels_label_Splenium of corpus callosum.nii.gz')
CC_Genu=$(find ${dt} -type f -name 'jhu-labels_label_Genu of corpus callosum.nii.gz')

cd /mnt/f/fMRI_DATA_Directory/scans/tbss/stats; 
fslstats -t all_FA_skeletonised.nii.gz -k $L_IFOF -M 
echo 'l_IFOF \n'
fslstats -t all_FA_skeletonised.nii.gz -k $R_IFOF -M 
echo 'r_IFOF\n'
fslstats -t all_FA_skeletonised.nii.gz -k $L_ILF -M 
echo 'l_ILF \n'
fslstats -t all_FA_skeletonised.nii.gz -k $R_ILF -M 
echo 'r_ILF \n'
fslstats -t all_FA_skeletonised.nii.gz -k $L_SLF -M 
echo 'l_SLF \n'
fslstats -t all_FA_skeletonised.nii.gz -k $R_SLF -M 
echo 'r_SLF \n'
fslstats -t all_FA_skeletonised.nii.gz -k $L_tempSLF -M 
echo 'l_temp_SLF \n'
fslstats -t all_FA_skeletonised.nii.gz -k $R_temp_SLF -M 
echo 'r_temp_SLF \n'
fslstats -t all_FA_skeletonised.nii.gz -k $L_UF -M 
echo 'l_UF \n'
fslstats -t all_FA_skeletonised.nii.gz -k $R_UF -M 
echo 'r_UF \n'
fslstats -t all_FA_skeletonised.nii.gz -k $CC_body -M 
echo 'CC_body \n'
fslstats -t all_FA_skeletonised.nii.gz -k $CC_Splenium -M 
echo 'CC_splenium \n'
fslstats -t all_FA_skeletonised.nii.gz -k $CC_Genu -M 
echo 'CC_Genu \n'
