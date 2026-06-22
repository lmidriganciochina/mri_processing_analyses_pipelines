#!/bin/bash 
## ------------------------------------------------------------------

# this is the code thaht I ran for the last analysis in <Rtrix for my disertation 
# Note that I have done a couple of changes from the steps online
# 1. I have done eddy correction and all the steps that go  through the fsl
#1. I have ran biasfield correction before creating the initial masks because I would get a hole in the 
# middle of the brain ( I needed to run it twice to get good corrrection
#3. I have put the fixel mask thershold higher from 0.10 because I would get all the grey matter in the analysis 
#4. I have added the inracranial volume as a nuisance regressor in the GLM
export root_data_folder=//data/Ghana_MRI_Data_lmid
export orig_data_dir=//data/Ghana_MRI_Data_lmid/orig_data_dir_new
mkdir -p $root_data_folder/data_dir_new
export data_dir=$root_data_folder/data_dir_new

for sub in $orig_data_dir/*; do 
	cp -a ${sub} $data_dir 
done 
# 


cd $data_dir
echo "I am in the ${data_dir} now. n\Starting to work with the data" 

###Converting the images to mif format
for_each * : mrconvert IN/DTI_opt_64_iso.dcm IN/dwi.mif -force

for_each * : mrconvert IN/DTI_b0_AP_A.dcm IN/mean_b0_AP.mif -force
#date
####denoising and unringing the images
#date
for_each * : dwidenoise IN/dwi.mif IN/dwi_den.mif -force
date
for_each * : mrdegibbs IN/dwi_den.mif IN/dwi_den_unring.mif -axes 0,2 -force
date
####extracting the b0 image from the reverse direction; only if there are multiple images in the reverse direction 
#date
#for_each * : mrmath IN/dwi_AP.mif mean IN/mean_b0_AP.mif -axis 3

#####extracting the b0 image from the PA main direction 
#date
for_each * : dwiextract IN/dwi_den_unring.mif IN/dwi_den_unring_ex.mif -force
date
for_each * : mrmath IN/dwi_den_unring_ex.mif  mean IN/mean_b0_PA.mif -axis 3 -force
date
######creating an averabe of teh b zeros
for_each * : mrcat IN/mean_b0_PA.mif IN/mean_b0_AP.mif -axis 3 IN/b0_pair.mif  -force
date
#####motion and distortion correction and also eddy current correction 

# this is the correction thorugh FSL, the PA is the The -pe_dir option to dwifslpreproc is used to specify the phase encoding direction of the acquisition. The -pe_dir AP in the example above refers to an anterior-posterior phase encoding direction, which is relatively commonly used for acquiring human data. For typical human data, change this to -pe_dir LR for a left-right phase encoding direction or -pe_dir SI for a superior-inferior phase encoding direction.
for_each * : dwifslpreproc IN/dwi_den_unring.mif IN/dwi_den_unring_preproc.mif -pe_dir PA -rpe_pair -se_epi IN/b0_pair.mif -force 

#####added in 
#date
#for_each * : dwibiascorrect ants IN/dwi_den_unring_preproc.mif IN/dwi_den_unring_preproc_unb.mif
#date
# rename if running the other bias field
for_each * : dwibiascorrect ants IN/dwi_den_unring_preproc.mif IN/dwi_den_unring_preproc_unbiased.mif -force

date
######creating a temporary binary mask 
for_each * : dwi2mask IN/dwi_den_unring_preproc_unbiased.mif IN/dwi_temp_mask.mif -force

date

# global intensity normalisation 
#mkdir -p ../dwinormalise/dwi_input

#mkdir ../dwinormalise/mask_input
#date
#for_each * : ln -sr IN/dwi_den_unring_preproc_unbiased.mif ../dwinormalise/dwi_input/IN.mif
#date
#for_each * : ln -sr IN/dwi_temp_mask.mif ../dwinormalise/mask_input/IN.mif
#date
############# Perform group intensity normalisation 
#dwinormalise group ../dwinormalise/dwi_input/ ../dwinormalise/mask_input/ ../dwinormalise/dwi_output/ ../dwinormalise/fa_template.mif ../dwinormalise/fa_template_wm_mask.mif 
#date
######## link the outputs back to the subj directories
#for_each ../dwinormalise/dwi_output/* : ln -sr IN PRE/dwi_den_unring_preproc_unbiased_norm.mif

#date
###### FIXEL_BASED analysis steps: 
#for_each * : dwi2response tournier IN/dwi_den_unring_preproc_unbiased_norm.mif IN/response.txt

#date

#responsemean */response.txt ../group_average_response.txt
#date
###### Unsampling the DW images

#for_each * : mrgrid IN/dwi_den_unring_preproc_unbiased_norm.mif regrid -vox 1.25 IN/dwi_den_unring_preproc_unbiased_norm_upsamp.mif
#date
#for_each * : dwi2mask IN/dwi_den_unring_preproc_unbiased_norm_upsamp.mif  IN/dwi_mask_upsampled.mif

#date
########## Fiber orientation distribution estimation 

#for_each * : dwiextract IN/dwi_den_unring_preproc_unbiased_norm_upsamp.mif - \| dwi2fod msmt_csd - ../group_average_response.txt IN/#wmfod.mif -mask IN/dwi_mask_upsampled.mif 
#mkdir -p ../template/fod_input
#mkdir ../template/mask_input
#date
########### SYmbolic link all FOD images (and masks) into a single input folder. To use the entire population to build a template 

#for_each * : ln -sr IN/wmfod.mif ../template/fod_input/PRE.mif
#date
#for_each * : ln -sr IN/dwi_mask_upsampled.mif ../template/mask_input/PRE.mif
#date
######## Run the template building as follows:
#population_template ../template/fod_input -mask_dir ../template/mask_input ../template/wmfod_template.mif -voxel_size 1.25
#date
######### register all subjects to the fod template 
#for_each * : mrregister IN/wmfod.mif -mask1 IN/dwi_mask_upsampled.mif ../template/wmfod_template.mif -nl_warp IN/#subject2template_warp.mif IN/template2subject_warp.mif
#date
######### Compute the template mask (intersection of all subject masks in template space) 
#for_each * : mrtransform IN/dwi_mask_upsampled.mif -warp IN/subject2template_warp.mif -interp nearest -datatype bit IN/#dwi_mask_in_template_space.mif
#date
####### compute the template mask as teh intersecation of all warped masks. 
#mrmath */dwi_mask_in_template_space.mif min ../template/template_mask.mif -datatype bit

#date
######## Compute a white matter template analysis fixel mask 
#fod2fixel -mask ../template/template_mask.mif -fmls_peak_value 0.195 ../template/wmfod_template.mif ../template/fixel_mask -force 
#mrinfo -size ../template/fixel_mask/directions.mif
#date
####### Warp FOD images to template space
#for_each * : mrtransform IN/wmfod.mif -warp IN/subject2template_warp.mif -reorient_fod no IN/fod_in_template_space_NOT_REORIENTED.mif -force
####### Segment fod images to estimate fixels and their aparent fibre density 
#for_each * : fod2fixel -mask ../template/template_mask.mif IN/fod_in_template_space_NOT_REORIENTED.mif IN/fixel_in_space_NOT_REORIENTED -afd fd.mif
#date
######### reorient fixels
#for_each * : fixelreorient IN/fixel_in_space_NOT_REORIENTED IN/subject2template_warp.mif IN/fixel_in_template_space
#date
#for_each * : fixelcorrespondence IN/fixel_in_template_space/fd.mif ../template/fixel_mask ../template/fd PRE.mif
#date
########## Compute the fiber cross-secation (FC) metric 
#date
#for_each * : warp2metric IN/subject2template_warp.mif -fc ../template/fixel_mask ../template/fc IN.mif

######## calculating the log of the FC

#mkdir ../template/log_fc
#cp ../template/fc/index.mif ../template/fc/directions.mif ../template/log_fc
#for_each * : mrcalc ../template/fc/IN.mif -log ../template/log_fc/IN.mif
 

######COmpute a combined measure of fiber density and cross_section(FDC)

#mkdir ../template/fdc 
#cp ../template/fc/index.mif ../template/fdc
#cp ../template/fc/directions.mif ../template/fdc
#for_each * : mrcalc ../template/fd/IN.mif ../template/fc/IN.mif -mult ../template/fdc/IN.mif 

########## Perform whole brain fiber tractography on the FOD template 


#cd ../template 
<<com 
date
#tckgen -angle 22.5 -maxlen 250 -minlen 10 -power 1.0 wmfod_template.mif -seed_image template_mask.mif -mask template_mask.mif -select 20000000 -cutoff 0.10 tracks_20_million.tck
date
#########reduce biases in teh tractogram 
#tcksift tracks_20_million.tck wmfod_template.mif tracks_2_million_sift.tck -term_number 2000000
######## generate fixel-fixel connectivity matrix
date
#fixelconnectivity fixel_mask/ tracks_2_million_sift.tck matrix/

######### smoothing fixel data using the fixel-fixel connectivity 
date
#fixelfilter fd smooth fd_smooth -matrix matrix/
date
#fixelfilter log_fc smooth log_fc_smooth -matrix matrix/
date
#fixelfilter fdc smooth fdc_smooth -matrix matrix/
date
cd ../template

# perform statistics analysis of FD, FC< and FDC (separately for each metric) 
fixelcfestats fd_smooth/ files.txt design_matrix.txt contrast_matrix.txt matrix/ stats_fd/ -force
date
fixelcfestats log_fc_smooth/ files.txt design_matrix.txt contrast_matrix.txt matrix/ stats_log_fc/ -force
date
fixelcfestats fdc_smooth/ files.txt design_matrix.txt contrast_matrix.txt matrix/ stats_fdc/ -force
date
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
com  

