#!/bin/bash 

echo "This code is for extracting ROI data into tables from teh FreeSurfer stats output"
# subjects data directory: 

export SUBJECTS_DIR=//data/Ghana_MRI_Data_lmid/StructT1/subjDir_FS_GHANA
# Subjects's file data directory ( if created) 

cd $SUBJECTS_DIR
# creating a .txt file with all the subjects' IDs from which the ROIs will be extracted 
###### create new list of IDs (with excluded subjects)########
<<C
if [ ! -f GHANA_ROI_IDs.txt ]; then 
	cd $SUBJECTS_DIR
ls -d * > GHANA_ROI_IDs.txt
#-d stands for directory;  * - stands for all the folders within that directory
fi 		
#cp //data/Ghana_MRI_Data_lmid/GHANA_TBSS_IDs_stats.txt $SUBJECTS_DIR/GHANA_TBSS_IDs_stats.txt
cd $SUBJECTS_DIR
#( aseg is segmentation - done for subcortical regions ) 
# white matter: 
<<C
##############################################################################
##########				###########
##########      SUBCORTICAL 	  	###########
##########				###########
echo "Starting ROI ectraction in subcortical and white matter"

asegstats2table --subjectsfile=GHANA_ROI_IDs.txt \
	--stats wmparc.stats \
	--skip \
	--all-segs \
	--tablefile wmparc.vol.table 


# grey matter: 
asegstats2table --subjectsfile=GHANA_ROI_IDs.txt \
	--stats aseg.stats \
	--skip \
	--all-segs \
	--tablefile subcortical_aseg.vol.table 


# brain volume data: 
asegstats2table --subjectsfile=GHANA_ROI_IDs.txt \
	--stats brainvol.stats \
	--skip \
	--all-segs \
	--tablefile brainvol.table 

echo "DONE with ROI ectraction in subcortical and white matter"		
# aparc is for parcelations, there are two atlases, the Desikan_killiany (bigger regions; xx.aparc.annot) and the Destrieux (smaller parcelatios; xx_aparc.a2009s.annot)

##############################################################################
##########				###########
##########      DESIKAN-KILLIAN   	###########
##########				###########


 # SURFACE AREA - CORTICAL PARC IN DESIKAN ATLAS
	################## LEFT HEM ##################
cd $SUBJECTS_DIR

echo "Starting ROI ectraction in cortical DK AREA"

aparcstats2table --hemi lh --subjectsfile=GHANA_ROI_IDs.txt \
	-m area \
	--skip \
	--parc aparc \
	--tablefile DK_lh.aparc.area.table 

	################## RIGHT HEM ##################
cd $SUBJECTS_DIR
aparcstats2table --hemi rh --subjectsfile=GHANA_ROI_IDs.txt \
	-m area \
	--skip \
	--parc aparc \
	--tablefile DK_rh.aparc.area.table 
	
echo "Done with ROI ectraction in cortical DK AREA"
	
#####################################################################################

 # SURFACE VOLUME - CORTICAL PARC IN DESIKAN ATLAS
	################## LEFT HEM ##################
cd $SUBJECTS_DIR

echo "Starting ROI ectraction in cortical DK VOLUME"

aparcstats2table --hemi lh --subjectsfile=GHANA_ROI_IDs.txt \
	-m volume \
	--skip \
	--parc aparc \
	--tablefile DK_lh.aparc.vol.table 
	
	################## RIGHT HEM ##################
cd $SUBJECTS_DIR
aparcstats2table --hemi rh --subjectsfile=GHANA_ROI_IDs.txt \
	-m volume \
	--skip \
	--parc aparc \
	--tablefile DK_rh.aparc.vol.table
	
echo "DONE with ROI ectraction in cortical DK VOLUME"
	
#####################################################################################

 # SURFACE THICKNESS - CORTICAL PARC IN DESIKAN ATLAS
	################## LEFT HEM ##################
cd $SUBJECTS_DIR

echo "Starting ROI ectraction in cortical DK THICKNESS"

aparcstats2table --hemi lh --subjectsfile=GHANA_ROI_IDs.txt \
	-m thickness \
	--skip \
	--parc aparc \
	--tablefile DK_lh.aparc.thickness.table 
	
	################## RIGHT HEM ##################
cd $SUBJECTS_DIR
aparcstats2table --hemi rh --subjectsfile=GHANA_ROI_IDs.txt \
	-m thickness \
	--skip \
	--parc aparc \
	--tablefile DK_rh.aparc.thickness.table

echo "DONE with ROI ectraction in cortical DK THICKNESS"
	
# SURFACE MEAN CURVATURE - CORTICAL PARC IN DESIKAN ATLAS
	################## LEFT HEM ##################
cd $SUBJECTS_DIR

echo "Starting ROI ectraction in cortical DK MEAN CURVATURE"

aparcstats2table --hemi lh --subjectsfile=GHANA_ROI_IDs.txt \
	-m meancurv \
	--skip \
	--parc aparc \
	--tablefile DK_lh.aparc.meancurv.table
	
	################## RIGHT HEM ##################
cd $SUBJECTS_DIR
aparcstats2table --hemi rh --subjectsfile=GHANA_ROI_IDs.txt \
	-m meancurv \
	--skip \
	--parc aparc \
	--tablefile DK_rh.aparc.meancurv.table 

echo "DONE with ROI ectraction in cortical DK MEAN CURVATURE"	

##############################################################################
##########			###########
##########      DESTRIEUX    	###########
##########			###########

# SURFACE AREA - CORTICAL PARC IN DESIKAN ATLAS
	################## LEFT HEM ##################
cd $SUBJECTS_DIR
echo "Starting ROI ectraction in cortical DES AREA"
aparcstats2table --hemi lh --subjectsfile=GHANA_ROI_IDs.txt \
	-m area \
	--skip \
	--parc aparc.a2009s \
	--tablefile DES_lh.aparc.a2009s.area.table 

	################## RIGHT HEM ##################
cd $SUBJECTS_DIR
aparcstats2table --hemi rh --subjectsfile=GHANA_ROI_IDs.txt \
	-m area \
	--skip \
	--parc aparc.a2009s \
	--tablefile DES_rh.aparc.a2009s.area.table 

echo "DONE with ROI ectraction in cortical DES AREA"
	
#####################################################################################

 # SURFACE VOLUME - CORTICAL PARC IN DESIKAN ATLAS
	################## LEFT HEM ##################
cd $SUBJECTS_DIR
echo "Starting ROI ectraction in cortical DES VOLUME"
aparcstats2table --hemi lh --subjectsfile=GHANA_ROI_IDs.txt \
	-m volume \
	--skip \
	--parc aparc.a2009s \
	--tablefile DES_lh.aparc.a2009s.vol.table 
	
	################## RIGHT HEM ##################
cd $SUBJECTS_DIR
aparcstats2table --hemi rh --subjectsfile=GHANA_ROI_IDs.txt \
	-m volume \
	--skip \
	--parc aparc.a2009s \
	--tablefile DES_rh.aparc.a2009s.vol.table 
	
echo "DONE with ROI ectraction in cortical DES VOLUME"
#####################################################################################

 # SURFACE THICKNESS - CORTICAL PARC IN DESIKAN ATLAS
	################## LEFT HEM ##################
cd $SUBJECTS_DIR
echo "Starting ROI ectraction in cortical DES THICKNESS"
aparcstats2table --hemi lh --subjectsfile=GHANA_ROI_IDs.txt \
	-m thickness \
	--skip \
	--parc aparc.a2009s \
	--tablefile DES_lh.aparc.a2009s.thickness.table 
	
	################## RIGHT HEM ##################
cd $SUBJECTS_DIR
aparcstats2table --hemi rh --subjectsfile=GHANA_ROI_IDs.txt \
	-m thickness \
	--skip \
	--parc aparc.a2009s \
	--tablefile DES_rh.aparc.a2009s.thickness.table 

echo "DONE with ROI ectraction in cortical DES THICKNESS"
	
# SURFACE MEAN CURVATURE - CORTICAL PARC IN DESIKAN ATLAS
	################## LEFT HEM ##################
cd $SUBJECTS_DIR
echo "Starting ROI ectraction in cortical DES MEAN CURVATURE"
aparcstats2table --hemi lh --subjectsfile=GHANA_ROI_IDs.txt \
	-m meancurv \
	--skip \
	--parc aparc.a2009s \
	--tablefile DES_lh.aparc.a2009s.meancurv.table 
	
	################## RIGHT HEM ##################
cd $SUBJECTS_DIR
aparcstats2table --hemi rh --subjectsfile=GHANA_ROI_IDs.txt \
	-m meancurv \
	--skip \
	--parc aparc.a2009s \
	--tablefile DES_rh.aparc.a2009s.meancurv.table 
	
echo "DONE with ROI ectraction in cortical DES MEAN CURVATURE"
	

# creating a table that will be used for the gLM model 

# grey matter: 
asegstats2table --subjectsfile=GHANA_ROI_IDs.txt \
	--etiv \
	--stats aseg.stats \
	--skip \
	--all-segs \
	--tablefile subcortical_percent_aseg.vol.table 
C

# grey matter: 10,49 -l,r,thalamus 11,50,-l,r,caudate 12,51,-l,r,putamen 13,52 -l,r,pallidum 17,53-hyppocampus 18,54- amygdala


asegstats2table --subjectsfile=GHANA_ROI_IDs.txt \
	--segno 10 11 12 13 17 18 49 50 51 52 53 54 \
	--stats aseg.stats \
	--skip \
	--all-segs \
	--tablefile subcortical_aseg_for_home.vol.table 
	
	
