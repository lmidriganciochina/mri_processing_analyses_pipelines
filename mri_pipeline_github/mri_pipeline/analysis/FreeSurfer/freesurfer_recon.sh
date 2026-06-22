#!/bin/bash
## ------------------------------------------------------------------
## Setting up the project
## ------------------------------------------------------------------


# setting up my directories 
############################

export FREESURFER_HOME=/usr/local/freesurfer
source $FREESURFER_HOME/SetUpFreeSurfer.sh

export SUBJECTS_DIR=/mnt/d/free_surfer_data/subjects/
cd $SUBJECTS_DIR # needs to the subj"s directory wiht their folders. 

#echo "i am printing  cr $cr" 
i_file=$(find ${cr} -type f -name '*.nii.gz')


for sub in */ do:
 cd $sub
 recon-all  -i ${i_file} -s $sub -all -qcache




#export SUBJECTS_DIR=/mnt/d/free_surfer_data/subjects

#recon-all -s S14_mo -qcache

# to collect all the names into a dir and put them in a .txt file
#dir > SubjList.txt
# loop to go through my subjects 
##############SMOOTH###########
#export new_cr=/mnt/d/free_surfer_data/subjects
#cd $new_cr


for word in $(cat SubjList.txt)  
 do
     cd $word
	recon-all -s $word -qcache
 cd ../
done


###########running the MRI-pre-proc
export new_cr=/mnt/d/free_surfer_data/subjects
cd $new_cr
cd FSGD/
tr '\r' '\n' < fsgd_file.txt > fsgd_file.fsgd

export new_cr=/mnt/d/free_surfer_data/subjects
cd $new_cr
export study="fsgd_file"


for hemi in lh rh; do
  for smoothing in 10; do
    for meas in volume thickness; do
      mris_preproc --fsgd FSGD/$study.fsgd \
        --cache-in {$meas}.fwhm{$smoothing}.fsaverage \
        --target fsaverage \
        --hemi {$hemi} \
        --out {$hemi}.{$meas}.{$study}.{$smoothing}.mgh
    done
  done
echo " Done wiht the pre-processing"
done


###########running the GLM
export new_cr=/mnt/d/free_surfer_data/subjects
cd $new_cr
#export study="fsgdMono_Multi"

for hemi in lh rh; do
  for smoothness in 10; do
    for meas in volume thickness; do
        mri_glmfit \
        --y {$hemi}.{$meas}.$study.{$smoothness}.mgh \
        --fsgd FSGD/$study.fsgd \
        --C Contrasts/mono-multi.mtx \
        --C Contrasts/multi-mono.mtx \
        --surf fsaverage {$hemi}  \
        --cortex  \
        --glmdir {$hemi}.{$meas}.$study.{$smoothness}.glmdir
    done
  done
echo "Done with the GLM"  
done

##########cluster correction 
for meas in thickness volume ; do
  for hemi in lh rh ; do
    for smoothness in 10; do 
      for dir in {$hemi}.{$meas}.$study.{$smoothness}.glmdir; do 
        mri_glmfit-sim \
          --glmdir {$dir} \
          --cache 1.3 pos \
          --cwp 0.05  \
          --2spaces
      done
    done
  done
done
#####################################################################################:
####				####
###	Data Analysis		####

Coments

<<Coments
export SUBJECTS_DIR=/mnt/d/free_surfer_data/subjects/
cd $SUBJECTS_DIR

#cd S1_mo
# to view the parcelations on the brain in color: 
#freeview -v mri/orig.mgz \
#mri/aparc+aseg.mgz:colormap=lut:opacity=0.4 \
#-f surf/lh.white:annot=aparc.annot

##########################################################################
#to view the contents of the LUT ( look Up Table) 
#less $FREESURFER_HOME/FreeSurferColorLUT.txt


##############to view the statistical output of the segmentation (called aseg.stat) containing VOLUMES of the specific structures. 
#cd $SUBJECTS_DIR
#cd S1_mo/stats
#less aseg.stats

#################### to view the cortical parcellation output (lh.aparc.stats and rh.aparc.stats) contains information such as "how bis is a structure" and the thikness of a structure. 
#cd $SUBJECTS_DIR
#cd S1_mo/stats
#less lh.aparc.stats

###########################################################################
#cd $SUBJECTS_DIR
#cd S1_mo
#freeview -f surf/lh.inflated 

############################################################################
 

# NOTE: because of a bug introduced by python 3 I needed to write the code as python2 $FREESURFER_HOME/bin/asegstats2table instead of only the command, so that the command uses the python2
# to create tables with segmentation voulume

cd $SUBJECTS_DIR
python2 $FREESURFER_HOME/bin/mris_anatomical_stats -subjects S1_mo S2_mo S3_mo S4_mo S5_mo S6_mo S7_mo S8_mo S9_mo S10_mo S11_mo S12_mo S13_mo S14_mo S15_mo S1_mu S2_mu S3_mu S4_mu S5_mu S6_mu S7_mu S8_mu S9_mu S10_mu S11_mu S12_mu S13_mu S14_mu S15_mu \
 


cd $SUBJECTS_DIR
python2 $FREESURFER_HOME/bin/asegstats2table --subjects S1_mo S2_mo S3_mo S4_mo S5_mo S6_mo S7_mo S8_mo S9_mo S10_mo S11_mo S12_mo S13_mo S14_mo S15_mo S1_mu S2_mu S3_mu S4_mu S5_mu S6_mu S7_mu S8_mu S9_mu S10_mu S11_mu S12_mu S13_mu S14_mu S15_mu \
	--segno 7 46 8 47 10 49 11 50 12 51 13 52 17 53 251 252 253 254 255 \
	--tablefile aseg_volume.table  


# to create a table with all the white matter parcellations means 

cd $SUBJECTS_DIR
python2 $FREESURFER_HOME/bin/asegstats2table --subjects S1_mo S2_mo S3_mo S4_mo S5_mo S6_mo S7_mo S8_mo S9_mo S10_mo S11_mo S12_mo S13_mo S14_mo S15_mo S1_mu S2_mu S3_mu S4_mu S5_mu S6_mu S7_mu S8_mu S9_mu S10_mu S11_mu S12_mu S13_mu S14_mu S15_mu \
	--stats wmparc.stats \
	--tablefile wmparc.vol.table 


# to create tables with surface areas of cortical parcellations in tghe Deskian atlas
# LEFT HEM 
cd $SUBJECTS_DIR
python2 $FREESURFER_HOME/bin/aparcstats2table --hemi lh --subjects S1_mo S2_mo S3_mo S4_mo S5_mo S6_mo S7_mo S8_mo S9_mo S10_mo S11_mo S12_mo S13_mo S14_mo S15_mo S1_mu S2_mu S3_mu S4_mu S5_mu S6_mu S7_mu S8_mu S9_mu S10_mu S11_mu S12_mu S13_mu S14_mu S15_mu \
--meas area \
--tablefile lh.aparc.area.table 

# RIGHT HEM 
cd $SUBJECTS_DIR
python2 $FREESURFER_HOME/bin/aparcstats2table --hemi rh \
--subjects S1_mo S2_mo S3_mo S4_mo S5_mo S6_mo S7_mo S8_mo S9_mo S10_mo S11_mo S12_mo S13_mo S14_mo S15_mo S1_mu S2_mu S3_mu S4_mu S5_mu S6_mu S7_mu S8_mu S9_mu S10_mu S11_mu S12_mu S13_mu S14_mu S15_mu \
--meas area \
--tablefile rh.aparc.area.table 

# LEFT HEM 
# to create tables with gray matter volume of cortical parcellations in tghe Deskian atlas
cd $SUBJECTS_DIR
python2 $FREESURFER_HOME/bin/aparcstats2table --hemi lh \
--subjects S1_mo S2_mo S3_mo S4_mo S5_mo S6_mo S7_mo S8_mo S9_mo S10_mo S11_mo S12_mo S13_mo S14_mo S15_mo S1_mu S2_mu S3_mu S4_mu S5_mu S6_mu S7_mu S8_mu S9_mu S10_mu S11_mu S12_mu S13_mu S14_mu S15_mu \
--meas volume
--tablefile lh.aparc.vol.table 

# RIGHT HEM
cd $SUBJECTS_DIR
python2 $FREESURFER_HOME/bin/aparcstats2table --hemi rh \
--subjects S1_mo S2_mo S3_mo S4_mo S5_mo S6_mo S7_mo S8_mo S9_mo S10_mo S11_mo S12_mo S13_mo S14_mo S15_mo S1_mu S2_mu S3_mu S4_mu S5_mu S6_mu S7_mu S8_mu S9_mu S10_mu S11_mu S12_mu S13_mu S14_mu S15_mu \
--meas volume \
--tablefile rh.aparc.vol.table 

# to create tables with thickness average  of cortical parcellations in the Deskian atlas
#LEFT HEM 
cd $SUBJECTS_DIR
python2 $FREESURFER_HOME/bin/aparcstats2table --hemi lh \
--subjects S1_mo S2_mo S3_mo S4_mo S5_mo S6_mo S7_mo S8_mo S9_mo S10_mo S11_mo S12_mo S13_mo S14_mo S15_mo S1_mu S2_mu S3_mu S4_mu S5_mu S6_mu S7_mu S8_mu S9_mu S10_mu S11_mu S12_mu S13_mu S14_mu S15_mu \
--meas thickness \
--tablefile lh.aparc.thickness.table 

# RIGTH HEM 
cd $SUBJECTS_DIR
python2 $FREESURFER_HOME/bin/aparcstats2table --hemi rh \
--subjects S1_mo S2_mo S3_mo S4_mo S5_mo S6_mo S7_mo S8_mo S9_mo S10_mo S11_mo S12_mo S13_mo S14_mo S15_mo S1_mu S2_mu S3_mu S4_mu S5_mu S6_mu S7_mu S8_mu S9_mu S10_mu S11_mu S12_mu S13_mu S14_mu S15_mu \
--meas thickness \
--tablefile rh.aparc.thickness.table 


# to create a table with the average thikness of each cortical parcellation in the Destrieux atlas. 
# LEFT HEM 
cd $SUBJECTS_DIR
python2 $FREESURFER_HOME/bin/aparcstats2table --hemi lh \
--subjects S1_mo S2_mo S3_mo S4_mo S5_mo S6_mo S7_mo S8_mo S9_mo S10_mo S11_mo S12_mo S13_mo S14_mo S15_mo S1_mu S2_mu S3_mu S4_mu S5_mu S6_mu S7_mu S8_mu S9_mu S10_mu S11_mu S12_mu S13_mu S14_mu S15_mu \
--meas volume \
--parc aparc.a2009s \
--tablefile lh.aparc.a2009.vol.table

# RIGHT HEM 
cd $SUBJECTS_DIR
python2 $FREESURFER_HOME/bin/aparcstats2table --hemi rh \
--subjects S1_mo S2_mo S3_mo S4_mo S5_mo S6_mo S7_mo S8_mo S9_mo S10_mo S11_mo S12_mo S13_mo S14_mo S15_mo S1_mu S2_mu S3_mu S4_mu S5_mu S6_mu S7_mu S8_mu S9_mu S10_mu S11_mu S12_mu S13_mu S14_mu S15_mu \
--meas volume \
--parc aparc.a2009s \
--tablefile rh.aparc.a2009.vol.table

# LEFT HEM 
cd $SUBJECTS_DIR
python2 $FREESURFER_HOME/bin/aparcstats2table --hemi lh \
--subjects S1_mo S2_mo S3_mo S4_mo S5_mo S6_mo S7_mo S8_mo S9_mo S10_mo S11_mo S12_mo S13_mo S14_mo S15_mo S1_mu S2_mu S3_mu S4_mu S5_mu S6_mu S7_mu S8_mu S9_mu S10_mu S11_mu S12_mu S13_mu S14_mu S15_mu \
--meas thickness \
--parc aparc.a2009s \
--tablefile lh.aparc.a2009.thickness.table

# RIGHT HEM 
cd $SUBJECTS_DIR
python2 $FREESURFER_HOME/bin/aparcstats2table --hemi rh \
--subjects S1_mo S2_mo S3_mo S4_mo S5_mo S6_mo S7_mo S8_mo S9_mo S10_mo S11_mo S12_mo S13_mo S14_mo S15_mo S1_mu S2_mu S3_mu S4_mu S5_mu S6_mu S7_mu S8_mu S9_mu S10_mu S11_mu S12_mu S13_mu S14_mu S15_mu \
--meas thickness \
--parc aparc.a2009s \
--tablefile rh.aparc.a2009.thickness.table

# LEFT HEM 
cd $SUBJECTS_DIR
python2 $FREESURFER_HOME/bin/aparcstats2table --hemi lh \
--subjects S1_mo S2_mo S3_mo S4_mo S5_mo S6_mo S7_mo S8_mo S9_mo S10_mo S11_mo S12_mo S13_mo S14_mo S15_mo S1_mu S2_mu S3_mu S4_mu S5_mu S6_mu S7_mu S8_mu S9_mu S10_mu S11_mu S12_mu S13_mu S14_mu S15_mu \
--meas area \
--parc aparc.a2009s \
--tablefile lh.aparc.a2009.area.table

# RIGHT HEM 
cd $SUBJECTS_DIR
python2 $FREESURFER_HOME/bin/aparcstats2table --hemi rh \
--subjects S1_mo S2_mo S3_mo S4_mo S5_mo S6_mo S7_mo S8_mo S9_mo S10_mo S11_mo S12_mo S13_mo S14_mo S15_mo S1_mu S2_mu S3_mu S4_mu S5_mu S6_mu S7_mu S8_mu S9_mu S10_mu S11_mu S12_mu S13_mu S14_mu S15_mu \
--meas area \
--parc aparc.a2009s \
--tablefile rh.aparc.a2009.area.table
<<Coment

