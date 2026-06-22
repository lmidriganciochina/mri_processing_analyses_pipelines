from nilearn import image, plotting
import matplotlib.pyplot as plt 
#%matplotlib
#%matplotlib inline
import numpy as np
import pylab as plt
import nibabel as nb
from pathlib import Path
import os, glob
import re
import os


subj_fldr = Path(r'/mnt/f/fMRI_DATA_Directory/scans/mono/S1/Funct_nii/motion parameters difference/');
print(subj_fldr)
os.chdir(subj_fldr)

TR = 1; 

#funct_fldr = validate_path(os.path.join(subject_fldr, 'Funct'))
#####PLotting the parameters from SPM

par = np.loadtxt('rp_f0303-0005-00011-000011-01.txt')
fig, axes = plt.subplots(2, 1, figsize=(15, 5))
axes[0].set_ylabel('rotation (degrees)')
axes[0].plot(np.rad2deg(par[:, 3:]))
axes[1].plot(par[:, :3])
axes[1].set_xlabel('time (TR)')
axes[1].set_ylabel('translation (mm)');
plt.show()


# Plot FSL's the motion paramters
par = np.loadtxt('005_br.nii.gz.par')
fig, axes = plt.subplots(2, 1, figsize=(15, 5))
axes[0].set_ylabel('rotation (degrees)')
axes[0].plot(np.rad2deg(par[:, :3]))
axes[1].plot(par[:, 3:])
axes[1].set_xlabel('time (TR)')
axes[1].set_ylabel('translation (mm)');
plt.show()


# Plotting the differences between the two parameter estimations
par1 = np.loadtxt('rp_f0303-0005-00011-000011-01.txt')
par2 = np.loadtxt('005_br.nii.gz.par')
fig, axes = plt.subplots(2, 1, figsize=(15, 5))
axes[0].set_ylabel('rotation (degrees)')
axes[0].plot(np.rad2deg(par1[:, 3:] - par2[:, :3]))
axes[1].plot(par1[:, :3] - par2[:, 3:])
axes[1].set_xlabel('time (TR)')
axes[1].set_ylabel('translation (mm)');
plt.show()
