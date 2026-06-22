# Pipeline Methodology Notes

## Data acquisition

- **Scanner**: [MRI scanner used in Ghana]
- **DWI sequence**: 64-direction DTI, isotropic 1mm voxels
- **Phase encoding**: PA primary, AP reverse (single b0 volume)
- **Structural T1**: TFE sequence
- **Subjects**: Pediatric cohort from the iLiNS Ghana study

## Key methodological decisions and rationale

### 1. Bias field correction before masking (FBA pipeline)
Running `dwibiascorrect ants` before `dwi2mask` prevents signal voids
in the center of the brain. Signal non-uniformity from the MRI scanner
confuses the mask algorithm, producing holes in the white matter.
Correction was run twice when needed to achieve adequate uniformity.
This is a departure from the standard MRtrix3 documentation order.

### 2. Fixel mask threshold (FBA pipeline)
Default: `fod2fixel -fmls_peak_value 0.10`
Used: `fod2fixel -fmls_peak_value 0.195`

The default threshold of 0.10 included gray matter voxels in the fixel
analysis for this dataset. Raising to 0.195 restricted the fixel mask
to genuine white matter while retaining crossing-fiber regions.
Always verify the fixel mask visually with `mrview` (fixel plot tool)
before proceeding to statistics.

### 3. Global intensity normalization FA threshold
Used: `dwinormalise group -fa_threshold 0.5`
Changed from default 0.4 because the default produced a mask that
excluded too much white matter in this pediatric cohort.

### 4. Intracranial volume as nuisance regressor
ICV was included as a covariate in all GLM design matrices to remove
head size variation as a confound. This is especially important in
pediatric and cross-cultural populations where head size varies
substantially across individuals.

### 5. eddy --repol flag
The `--repol` (replace outliers) flag was used in eddy current
correction. This replaces signal outlier slices (caused by motion
during acquisition) with model-based predictions, improving data
quality particularly in data from young children who move more
during scanning.

### 6. Phase encoding parameters (topup datain.txt)
The datain.txt parameters were calculated as:
`Echo Spacing * 0.001 * (EPI factor - 1)`
from the MRI protocol PDF. Verify these values for your specific
acquisition before running topup.

## Template construction (FBA)

The population FOD template was built from a selected subset of
subjects (balanced across groups) using `population_template`.
Subject IDs used for template construction are listed in
`FBA_template_IDs.txt`.

Recommendation: Use 20-40 subjects for template construction,
balanced across experimental groups. Do not use all subjects
if the dataset is large — a representative subset is sufficient
and computationally faster.

## Statistical design

### FBA (fixelcfestats)
- Test: Connectivity-based fixel enhancement (CFE)
- Files required in template directory:
  - `files.txt` — ordered list of subject FD/log_FC/FDC files
  - `design_matrix.txt` — one row per subject
  - `contrast_matrix.txt` — contrast vectors
- Nuisance regressors: intracranial volume, age (if applicable)

### DTI/TBSS (randomise)
- Test: TFCE (`--T2` flag) — recommended over cluster-based thresholding
- `randomise_parallel` used for computational efficiency
- Default 5000 permutations; 10000 recommended if time permits

### FreeSurfer GLM (mri_glmfit)
- FSGD file specifies group membership and continuous covariates
- Contrasts specified as separate `.mtx` files
- Cluster correction via `mri_glmfit-sim` (Monte Carlo, 1.3 threshold)

## Software versions used

| Tool | Version |
|---|---|
| MRtrix3 | 3.0.4 |
| FSL | 6.0.5 |
| FreeSurfer | 7.x |
| ANTs | 2.3.x |
| TractSeg | 2.x |
| dcm2niix | 1.0.x |

## Reference documentation

- MRtrix3 FBA tutorial: https://mrtrix.readthedocs.io/en/latest/fixel_based_analysis/
- FSL TBSS: https://fsl.fmrib.ox.ac.uk/fsl/docs/#/diffusion/tbss
- FreeSurfer: https://surfer.nmr.mgh.harvard.edu/fswiki
- TractSeg: https://github.com/MIC-DKFZ/TractSeg
