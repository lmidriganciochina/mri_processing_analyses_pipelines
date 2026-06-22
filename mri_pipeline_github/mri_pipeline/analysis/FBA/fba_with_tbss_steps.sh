#!/bin/bash 
## ------------------------------------------------------------------

# this is the code thaht I ran for the FBA analysis in MRtrix  
# Note that I have done a couple of changes from the steps online
# 1. I have done eddy correction and all the steps that go  through the fsl
#1. I have ran biasfield correction before creating the initial masks because I would get a hole in the 
# middle of the brain ( I needed to run it twice to get good corrrection
#3. I have put the fixel mask thershold higher from 0.10 because I would get all the grey matter in the analysis 

export root_data_folder=//data/Ghana_MRI_Data_lmid

cd $root_data_folder 
mkdir GHANA_FBA

#####################


export GHANA_FBA=$root_data_folder/GHANA_FBA




################
# PREPROCESSING
################
cd $GHANA_FBA 

echo "I am in the ${GHANA_FBA} now. n\Starting to work with the data" 
# the IN is there to be substituted with each of the subject's directories. 

 ##################
 ## ALL preprocessing steps were done through FSL 
 # here are the files; converting them t mif format for usage in the MRtrix: 
 
 # The temporary binary mask : 
 #bet_topup_unwarped_brain_mask.nii.gz
 
 # the eddy corrected, outlier corrected and topup merged DWI image: 
 #eddy_warped_dwi.eddy_outlier_free_data.nii.gz
 
 # the bvecs 
 # DTI_opt_64_isoDTIopt64iso.bvec
 # the bvals 
 # DTI_opt_64_isoDTIopt64iso.bval
 
<<C
 ###Converting the images to mif format
for_each * : mrconvert -fslgrad IN/DTI_opt_64_isoDTIopt64iso.bvec IN/DTI_opt_64_isoDTIopt64iso.bval IN/eddy_warped_dwi.eddy_outlier_free_data.nii.gz IN/dwi.mif

for_each * : mrconvert IN/bet_topup_unwarped_brain_mask.nii.gz IN/dwi_temp_mask.mif 



################################################################
#CLEANING UP
# this loop deletes all .nii.gz and other files that were created by the FSL TBSS analysis and preprocessing files if one wants to restart all the processing from zero ( which I did many times)


cd $GHANA_FBA 
echo " ${GHANA_FBA}" 

for sub in ./*; do 
	echo "$sub"
	cd $sub
	cp bet_topup_unwarped_brain_mask.nii.gz  mask.nii.gz
	cp eddy_warped_dwi.eddy_outlier_free_data.nii.gz  dwi_outlier_free_eddy.nii.gz
	rm  *.nii.gz
	rm *.txt
	rm -r eddy_warped_dwi.qc
	rm mean_PA_AP.topup_log
	find  . -name 'eddy_warped*' -exec rm {} \;
	
	cd ..	
done 

############################################################################ 
 # continuing the preprocessing with MRtrix: 


C
####added in 
date
cd $GHANA_FBA
for_each * : dwibiascorrect ants IN/dwi.mif IN/dwi_den_unring_preproc_unbiased.mif -force

 
# Global Intensity Normalization Across Subjects 
mkdir -p ../dwinormalise/dwi_input 

mkdir -p ../dwinormalise/mask_input

date
for_each * : ln -sr IN/dwi_den_unring_preproc_unbiased.mif ../dwinormalise/dwi_input/IN.mif 
date
for_each * : ln -sr IN/dwi_temp_mask.mif ../dwinormalise/mask_input/IN.mif 

date



############# Perform group intensity normalisation 
dwinormalise group -fa_threshold 0.5 ../dwinormalise/dwi_input/ ../dwinormalise/mask_input/ ../dwinormalise/dwi_output/ ../dwinormalise/fa_template.mif ../dwinormalise/fa_template_wm_mask.mif  

 # #### CORECT IF NEEDED I have changed the -fa_threshold to 0.3 ( the norm is 0.4) since I felt like the FA mask was including too little. 
<<C
cd $GHANA_FBA
date


######## link the outputs back to the subj directories
for_each ../dwinormalise/dwi_output/* : ln -sr IN PRE/dwi_den_unring_preproc_unbiased_norm.mif 


###### FIXEL_BASED analysis steps: 
cd $GHANA_FBA
date
for_each * : dwi2response tournier IN/dwi_den_unring_preproc_unbiased_norm.mif IN/response.txt -force

date

responsemean */response.txt ../group_average_response.txt -force
date
###### Unsampling the DW images

for_each * : mrgrid IN/dwi_den_unring_preproc_unbiased_norm.mif regrid -vox 1.25 IN/dwi_den_unring_preproc_unbiased_norm_upsamp.mif -force
date
for_each * : dwi2mask IN/dwi_den_unring_preproc_unbiased_norm_upsamp.mif  IN/dwi_mask_upsampled.mif -force 

#It is absolutely crucial to check at this stage that all individual subject masks include all regions of the brain that are intended to be analysed. Fibre orientation distributions will only be computed within these masks; and at a later step (in template space) the analysis mask will be restricted to the intersection of all masks, so any individual subject mask which excludes a certain region, will result in this region being excluded from the entire analysis (unless a more advanced pipeline is followed; see Mitigating the effects of brain cropping (https://mrtrix.readthedocs.io/en/latest/fixel_based_analysis/mitigating_brain_cropping.html#mitigating-brain-cropping)). Masks appearing too generous or otherwise including non-brain regions should generally not cause any concerns at this stage. Hence, if in doubt, it is advised to always err on the side of inclusion (of regions) at this stage. Manually correct the masks if necessary.

date

<<C
########## Fiber orientation distribution estimation 

for_each * : dwiextract IN/dwi_den_unring_preproc_unbiased_norm_upsamp.mif - \| dwi2fod msmt_csd - ../group_average_response.txt IN/wmfod.mif -mask IN/dwi_mask_upsampled.mif -force 


########################################################################
###########START HERE######################

cd $GHANA_FBA
mkdir -p ../template/fod_input
mkdir -p ../template/mask_input
date

########### SYmbolic link all FOD images (and masks) into a single input folder. To use the entire population to build a template 

#for_each * : ln -sr IN/wmfod.mif ../template/fod_input/PRE.mif
#date
#for_each * : ln -sr IN/dwi_mask_upsampled.mif ../template/mask_input/PRE.mif
#date


################
# Since I am creating the template from previously selected 40 participants (20 control and 20 patients). 
# Copy the subjects FOD images in the folder "fod_input"; copy corresponding masks in "mask_input)
#############################################
##############################################
date 	
cd $root_data_folder
if [ ! -f sub_IDs_GHANA_FBA.txt ]; then 
	cd $GHANA_FBA
ls -d * > ../sub_IDs_GHANA_FBA.txt
#-d stands for directory;  * - stands for all the folders within that directory
fi 

###########

#RENAME
cd $root_data_folder 
for f in `cat grouping_zero_tbss.txt`; do 
	echo ${f} 
	cd $GHANA_FBA
	mv "${f}" "ZERO_${f}"
	cd ..
done;

pwd 

cd $root_data_folder 

for o in `cat grouping_one_tbss.txt`; do 
	echo ${o} 
	cd $GHANA_FBA/
	mv "${o}" "ONE_${o}"
	cd ..	
done;  

cd $root_data_folder 

date 

# I need a .txt file that contains all my Control group IDs 

for sub in `cat FBA_template_IDs.txt` ; do 
	echo ${sub}
	cd $GHANA_FBA/$sub/
	cp wmfod.mif $root_data_folder/template/fod_input/${sub}_wmfod.mif
	cp dwi_mask_upsampled.mif $root_data_folder/template/mask_input/${sub}_mask_ups.mif
	cd ..
	cd ..
done 

######## Run the template building as follows:
cd $GHANA_FBA
population_template ../template/fod_input -mask_dir ../template/mask_input ../template/wmfod_template.mif -voxel_size 1.25
date

######### register all subjects to the fod template 
cd $GHANA_FBA
for_each * : mrregister IN/wmfod.mif -mask1 IN/dwi_mask_upsampled.mif ../template/wmfod_template.mif -nl_warp IN/subject2template_warp.mif IN/template2subject_warp.mif -force
date
######### Compute the template mask (intersection of all subject masks in template space) 
for_each * : mrtransform IN/dwi_mask_upsampled.mif -warp IN/subject2template_warp.mif -interp nearest -datatype bit IN/dwi_mask_in_template_space.mif -force
date
####### compute the template mask as the intersection of all warped masks. 
mrmath */dwi_mask_in_template_space.mif min ../template/template_mask.mif -datatype bit -force

date
cd $GHANA_FBA
######## Compute a white matter template analysis fixel mask 
fod2fixel -mask ../template/template_mask.mif -fmls_peak_value 0.10 ../template/wmfod_template.mif ../template/fixel_mask  -force

cd $GHANA_FBA
### COPY OF THE SAME COMMAND WITH A DIFFERENT PEAK VALUE :(WORKED FOR ME)  
fod2fixel -mask ../template/template_mask.mif -fmls_peak_value 0.195 ../template/wmfod_template.mif ../template/fixel_mask -force 

##################################################
#This step ultimately determines the fixel mask in which statistical analysis will be performed, and hence also which fixels’ statistics can contribute to others via the CFE mechanism; so it may have a substantial impact on the final result. Essentially, it can be detrimental to the result if the threshold value specified via the -fmls_peak_value is too high and hence excludes genuine white matter fixels. This risk is substantially higher in voxels containing crossing fibres (and higher the more fibres are crossing in a single voxel). Even though 0.1 has been observed to be a reasonable value for single-tissue CSD population templates, it is still strongly advised to visualise the output fixel mask using mrview. Do this by opening the index.mif found in ../template/fixel_mask via the fixel plot tool. If, with respect to known or normal anatomy, fixels are missing (especially paying attention to crossing areas), regenerate the mask with a lower value supplied to the -fmls_peak_value option. At the same time, try to avoid introducing too many noisy fixels, especially in gray matter areas. For single-tissue CSD, this balance is however not always easy to find. For an adult human brain template, and using an isotropic template voxel size of 1.25 mm, it is expected to have several hundreds of thousands of fixels in the fixel mask (you can check this by mrinfo -size ../template/fixel_mask/directions.mif, and looking at the size of the image along the first dimension).
#


####################################################
# Check the number of fixels in the mask, there should be several hundred of thousands of fixels 
#### several hundreds of thousands of fixels in the fixel mask (you can check this by mrinfo -size ../template/fixel_mask/directions.mif, and looking at the size of the image along the first dimension).


#cd $GHANA_FBA
#mrinfo -size ../template/fixel_mask/directions.mif 


date
cd $GHANA_FBA
####### Warp FOD images to template space ########

for_each * : rm -r IN/fixel_in_space_NOT_REORIENTED
for_each * : rm -r IN/fixel_in_template_space

for_each * : mrtransform IN/wmfod.mif -warp IN/subject2template_warp.mif -reorient_fod no IN/fod_in_template_space_NOT_REORIENTED.mif -force

####### Segment fod images to estimate fixels and their aparent fibre density ###############
for_each * : fod2fixel -mask ../template/template_mask.mif IN/fod_in_template_space_NOT_REORIENTED.mif IN/fixel_in_space_NOT_REORIENTED -afd fd.mif -force
date
######### reorient fixels #####################
for_each * : fixelreorient IN/fixel_in_space_NOT_REORIENTED IN/subject2template_warp.mif IN/fixel_in_template_space 
date
for_each * : fixelcorrespondence IN/fixel_in_template_space/fd.mif ../template/fixel_mask ../template/fd PRE.mif -force
date
########## Compute the fiber cross-secation (FC) metric 
date
for_each * : warp2metric IN/subject2template_warp.mif -fc ../template/fixel_mask ../template/fc IN.mif -force


c
cd $GHANA_FBA

######## calculating the log of the FC

mkdir ../template/log_fc
cp ../template/fc/index.mif ../template/fc/directions.mif ../template/log_fc
for_each * : mrcalc ../template/fc/IN.mif -log ../template/log_fc/IN.mif  -force
 

######COmpute a combined measure of fiber density and cross_section(FDC)

mkdir ../template/fdc 
cp ../template/fc/index.mif ../template/fdc
cp ../template/fc/directions.mif ../template/fdc
for_each * : mrcalc ../template/fd/IN.mif ../template/fc/IN.mif -mult ../template/fdc/IN.mif -force

########## Perform whole brain fiber tractography on the FOD template 


cd $GHANA_FBA 
cd ../template 

date
tckgen -angle 22.5 -maxlen 250 -minlen 10 -power 1.0 wmfod_template.mif -seed_image template_mask.mif -mask template_mask.mif -select 20000000 -cutoff 0.10 tracks_20_million.tck -force
# the recommended cutoff is 0.10
date
#########reduce biases in teh tractogram 
tcksift tracks_20_million.tck wmfod_template.mif tracks_2_million_sift.tck -term_number 2000000 -force
######## generate fixel-fixel connectivity matrix
date
fixelconnectivity fixel_mask/ tracks_2_million_sift.tck matrix/ -force

######### smoothing fixel data using the fixel-fixel connectivity 
date
fixelfilter fd smooth fd_smooth -matrix matrix/ -force
date
fixelfilter log_fc smooth log_fc_smooth -matrix matrix/ -force
date
fixelfilter fdc smooth fdc_smooth -matrix matrix/ -force
date


##########################################################
###   Here is where I need to have the groups ########### 
cd $GHANA_FBA

cd ../template

# perform statistics analysis of FD, FC< and FDC (separately for each metric) 
fixelcfestats fd_smooth/ files.txt design_matrix.txt contrast_matrix.txt matrix/ stats_fd/ -force
date
fixelcfestats log_fc_smooth/ files.txt design_matrix.txt contrast_matrix.txt matrix/ stats_log_fc/ -force
date
fixelcfestats fdc_smooth/ files.txt design_matrix.txt contrast_matrix.txt matrix/ stats_fdc/ -force
date

################################################################
# edit the tracks to visualize them : 
tckedit tracks_2_million_sift.tck -num 200000 tracks_200k_sift.tck -force
date
# map the fixel values to streamline points, save them into a "track scalar file" 

fixel2tsf stats_fdc/fwe_1mpvalue_t1.mif tracks_200k_sift.tck fdc_1mpvalue_t1.tsf -force
date
fixel2tsf stats_fdc/abs_effect_t1.mif tracks_200k_sift.tck fdc_abs_effect_t1.tsf -force
date
fixel2tsf stats_fdc/fwe_1mpvalue_t2.mif tracks_200k_sift.tck fdc_1mpvalue_t2.tsf -force
date
fixel2tsf stats_fdc/abs_effect_t2.mif tracks_200k_sift.tck fdc_abs_effect_t2.tsf -force
date

fixel2tsf stats_fd/fwe_1mpvalue_t1.mif tracks_200k_sift.tck fd_1mpvalue_t1.tsf -force
date
fixel2tsf stats_fd/abs_effect_t1.mif tracks_200k_sift.tck fd_abs_effect_t1.tsf -force
date
fixel2tsf stats_fd/fwe_1mpvalue_t2.mif tracks_200k_sift.tck fd_1mpvalue_t2.tsf -force
date
fixel2tsf stats_fd/abs_effect_t2.mif tracks_200k_sift.tck fd_abs_effect_t2.tsf -force
date

fixel2tsf stats_log_fc/fwe_1mpvalue_t1.mif tracks_200k_sift.tck log_fc_1mpvalue_t1.tsf -force
date
fixel2tsf stats_log_fc/abs_effect_t1.mif tracks_200k_sift.tck log_fc_abs_effect_t1.tsf -force
date
fixel2tsf stats_log_fc/fwe_1mpvalue_t2.mif tracks_200k_sift.tck log_fc_1mpvalue_t2.tsf -force
date
fixel2tsf stats_log_fc/abs_effect_t2.mif tracks_200k_sift.tck log_fc_abs_effect_t2.tsf -force
date
C
  

