#!/bin/bash 
## ----

#this code will perform the roi extraction on my FBA white matter template for ROI analysis

export root_data_folder=//data/Ghana_MRI_Data_lmid
export GHANA_FBA=$root_data_folder/GHANA_FBA

cd $root_data_folder 

cd template_basic_last


<<C
# convert my FOD tempate to peaks
sh2peaks wmfod_template.mif  template_peaks.mif

# creating the ROIs based on the FOD template
mrconvert template_peaks.mif template_peaks.nii.gz

#flip_peaks -i template_peaks_orig.nii.gz -o template_peaks.nii.gz -a z


TractSeg -i template_peaks.nii.gz --output_type tract_segmentation --preprocess
TractSeg -i template_peaks.nii.gz --output_type endings_segmentation --preprocess
TractSeg -i template_peaks.nii.gz --output_type TOM 
TractSeg -i template_peaks.nii.gz
Tracking -i template_peaks.nii.gz --tracking_format tck 


#TractSeg -i template_peaks.nii.gz -o template/ --output_type tract_segmentation TractSeg -i template_peaks.nii.gz -o template/ --output_type endings_segmentation TractSeg -i template_peaks.nii.gz -o template/ --output_type TOM Tracking -i template_peaks.nii.gz -o template/ --tracking_format tck --nr_fibers 10000


# CONVERTING THE trats to fixel masks 
cd //data/Ghana_MRI_Data_lmid/template_basic_last/tractseg_output/TOM_trackings

mkdir tkc_2_fixles

for_each * : mkdir tkc_2_fixles/PRE

for_each * : tck2fixel //data/Ghana_MRI_Data_lmid/template_basic_last/tractseg_output/TOM_trackings/PRE.tck //data/Ghana_MRI_Data_lmid/template_basic_last/fixel_mask //data/Ghana_MRI_Data_lmid/template_basic_last/tractseg_output/TOM_trackings/tkc_2_fixles/PRE  PRE.mif
##########################################################################

#TRACT NAmes 
#AF_left,AF_right,
#CC_1,CC_2,CC_3,CC_4,CC_5,CC_6,CC_7,
#CG_left,CG_right,
#ICP_left,ICP_right,
#IFO_left,IFO_right,
#ILF_left,ILF_right,
#UF_left,UF_right,
#SLF_I_left,SLF_I_right,SLF_II_left,SLF_II_right,SLF_III_left,SLF_III_right
#T_OCC_left,T_OCC_right,
#ST_OCC_left,ST_OCC_right,
#ATR_left,ATR_right
c
<<C
cd /mnt/d/liuda/template/log_fc_smooth
#export mask=/mnt/d/template/tractseg_output/FOD_iFOD2_trackings/tkc_2_fixles/T_OCC_right/T_OCC_right.mif

export mask=/mnt/d/liuda/template/tractseg_output/TOM_trackings/tkc_2_fixles/AF_right/AF_right.mif

echo "the bundle is $mask"
mrstats -mask $mask mono_s1.mif
echo 'mono_s3'
mrstats -mask $mask mono_s3.mif
echo 'mono_s4'
mrstats -mask $mask mono_s4.mif
echo 'mono_s5'
mrstats -mask $mask mono_s5.mif
echo 'mono_s6'
mrstats -mask $mask mono_s6.mif
echo 'mono_s7'
mrstats -mask $mask mono_s7.mif
echo 'mono_s8'
mrstats -mask $mask mono_s8.mif
echo 'mono_s9'
mrstats -mask $mask mono_s9.mif
echo 'mono_s10'
mrstats -mask $mask mono_s10.mif
echo 'mono_s11'
mrstats -mask $mask mono_s11.mif
echo 'mono_s12'
mrstats -mask $mask mono_s12.mif
echo 'mono_s13'
mrstats -mask $mask mono_s13.mif
echo 'mono_s14'
mrstats -mask $mask mono_s14.mif
echo 'mono_s15'
mrstats -mask $mask mono_s15.mif
echo "multilinguals"
echo 'multi_s1'
mrstats -mask $mask multi_s1.mif
echo 'multi_s2'
mrstats -mask $mask multi_s2.mif
echo 'multi_s3'
mrstats -mask $mask multi_s3.mif
echo 'multi_s4'
mrstats -mask $mask multi_s4.mif
echo 'multi_s5'
mrstats -mask $mask multi_s5.mif
echo 'multi_s6'
mrstats -mask $mask multi_s6.mif
echo 'multi_s7'
mrstats -mask $mask multi_s7.mif
echo 'multi_s8'
mrstats -mask $mask multi_s8.mif
echo 'multi_s9'
mrstats -mask $mask multi_s9.mif
echo 'multi_s10'
mrstats -mask $mask multi_s10.mif
echo 'multi_s11'
mrstats -mask $mask multi_s11.mif
echo 'multi_s12'
mrstats -mask $mask multi_s12.mif
echo 'multi_s13'
mrstats -mask $mask multi_s13.mif
echo 'multi_s14'
mrstats -mask $mask multi_s14.mif
echo 'multi_s15'
mrstats -mask $mask multi_s15.mif

#for_each /mnt/d/template/tractseg_output/FOD_iFOD2_trackings/tkc_2_fixles/NAME/* : cd NAME \| for_each /mnt/d/template/fd/* :  mrstats -mask NAME.mif IN

#cd /mnt/d/template/fd
#mrstats -mask /mnt/d/template/tractseg_output/FOD_iFOD2_trackings/tkc_2_fixles/AF_left.mif multi_s1.mif
########################################
# tracking with MRTrix 
<<COMMENT
C
mkdir ./tracking_with_mrtrix

export tract_dir=$root_data_folder/template_basic_last/tracking_with_mrtrix

tckgen  -seed_sphere -9,48,22,2  -seed_direction 1,0,0 wmfod_template.mif $tract_dir/UF.tck 

tckgen  -seed_sphere -9,-67,-22,2 -seed_direction 0,1,0 wmfod_template.mif $tract_dir/Cerr.tck 

tckgen  -seed_sphere 2,12,19,2 -seed_direction 0,0,1 wmfod_template.mif  $tract_dir/Midbrain.tck 

tckgen  -seed_sphere 2,1,9,2 -seed_direction 0,0,1 wmfod_template.mif  $tract_dir/Midbrain2.tck 

tckgen  -seed_sphere -23,-57,21,2 -seed_direction 0,1,0 wmfod_template.mif $tract_dir/ForcM.tck 

tckgen  -seed_sphere -23,-44,65,2  -seed_direction 0,0,1 wmfod_template.mif $tract_dir/Sus.tck 

tckgen  -seed_sphere 13,-8,55,2  -seed_direction 0,0,1 wmfod_template.mif $tract_dir/CST.tck 

tckgen  -seed_sphere 27,7,26,2  -seed_direction 0,1,0 wmfod_template.mif $tract_dir/IFO.tck
 
tckgen  -seed_sphere 33,7,24,2 -seed_direction 0,0,1  wmfod_template.mif $tract_dir/Middle.tck 

tckgen  -seed_sphere 30,-41,51,2  -seed_direction 0,0,1 wmfod_template.mif  $tract_dir/SLF.tck 

tckgen -seed_sphere 22,-10,41,2  -seed_direction 0,0,1 wmfod_template.mif $tract_dir/Middle2.tck 

tckgen  -seed_sphere 7,-8,41,2 -seed_direction 1,0,0 wmfod_template.mif $tract_dir/CC.tck
 
tckgen  -seed_sphere -22,30,16,2  -seed_direction 0,1,0 wmfod_template.mif $tract_dir/RA.tck 

tckgen  -seed_sphere -30,-50,20,2  -seed_direction 0,1,0 wmfod_template.mif $tract_dir/IFO_R.tck 

tckgen -seed_sphere -8,-3,46,2  -seed_direction 0,1,0 wmfod_template.mif $tract_dir/SLFm.tck 

tckgen  -seed_sphere -47,-47,21,2  -seed_direction 1,0,0 wmfod_template.mif $tract_dir/R.tck 

C 


