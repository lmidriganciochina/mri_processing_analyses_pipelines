# Ghana MRI Neuroimaging Pipeline

End-to-end neuroimaging analysis pipeline developed for the **International Lipid-Based Nutrient Supplements (iLiNS) study** — a longitudinal randomized controlled trial examining the effects of prenatal and postnatal nutritional supplementation on brain development in children in Ghana, Africa.

This pipeline covers the complete analysis workflow from raw DICOM data through statistical inference, across three complementary white matter and structural analysis approaches:

- **Fixel-Based Analysis (FBA)** — fiber density, fiber cross-section, and combined FDC using MRtrix3
- **Diffusion Tensor Imaging / Tract-Based Spatial Statistics (DTI/TBSS)** — FA, MD, AD, RD using FSL
- **Structural MRI** — cortical thickness, surface area, volume, and subcortical segmentation using FreeSurfer

Related publications:

> Ayete Labi FB, **Midrigan-Ciochina L**, et al. (2026). Randomized prenatal/postnatal nutrient supplementation shows no long-term impact on cortical gray matter. *Frontiers in Human Neuroscience.* doi: 10.3389/fnhum.2025.1672317

> **Midrigan-Ciochina L**, Vodacek KP, Sewell C, Corina DP. (2024). White Matter Brain Differences in Monolingual and Highly Proficient Multilingual Speakers. *Neurobiology of Language (MIT Press), 5*(2), 497–527. doi: 10.1162/nol_a_00144

---

## Repository structure

```
ghana_mri_pipeline/
├── preprocessing/
│   ├── FSL/
│   │   ├── dti_convert_preprocess.sh     # DICOM → NIfTI, topup, eddy correction
│   │   └── file_organizer.sh             # Unzip, organize, rename raw DICOM files
│   └── MRtrix/
│       └── fba_preprocessing.sh          # MRtrix FBA preprocessing pipeline
│
├── analysis/
│   ├── FBA/
│   │   ├── fba_main_pipeline.sh          # Full FBA: FOD → template → fixels → stats
│   │   ├── fba_with_tbss_steps.sh        # FBA pipeline with TBSS integration
│   │   └── fba_new_version.sh            # Updated FBA pipeline variant
│   ├── DTI_TBSS/
│   │   ├── dti_tbss_main.sh              # Full DTI/TBSS pipeline (FA, MD, AD, RD)
│   │   └── dti_tbss_new.sh               # Updated DTI/TBSS pipeline variant
│   ├── FreeSurfer/
│   │   ├── freesurfer_recon.sh           # recon-all + GLM + cluster correction
│   │   └── freesurfer_struct.sh          # Structural preprocessing with recon-all
│   └── ROI/
│       ├── roi_dti_extraction.sh         # ROI extraction from DTI/TBSS skeleton (FSL)
│       ├── roi_fba_extraction.sh         # ROI extraction using TractSeg + fixel masks
│       ├── tractseg_fba.sh               # TractSeg tract segmentation on FOD template
│       └── struct_roi_extraction.sh      # FreeSurfer ROI table extraction
│
├── utils/
│   └── plotting_motion.py                # Motion parameter visualization (SPM + FSL)
│
├── docs/
│   └── pipeline_overview.md             # Detailed methodology notes
│
├── requirements.txt                      # Software dependencies
└── README.md
```

---

## Software requirements

| Tool | Version tested | Purpose |
|---|---|---|
| **MRtrix3** | 3.0.4 | FBA, FOD estimation, tractography, fixel analysis |
| **FSL** | 6.0.5 | Topup, eddy, TBSS, randomise, fslstats |
| **FreeSurfer** | 7.x | recon-all, cortical parcellation, subcortical segmentation |
| **ANTs** | 2.3.x | Bias field correction (`dwibiascorrect ants`) |
| **TractSeg** | 2.x | Automated white matter tract segmentation |
| **dcm2niix** | 1.0.x | DICOM to NIfTI conversion |
| **Python** | 3.8+ | Motion plotting utilities |

Python packages for `utils/`:
```
nilearn
nibabel
matplotlib
numpy
```

---

## Pipeline overview

### Stage 1 — Data organization
`preprocessing/FSL/file_organizer.sh`

Unzips raw DICOM archives, organizes into subject directories, and appends `.dcm` extensions for software compatibility.

### Stage 2 — DWI preprocessing (FSL)
`preprocessing/FSL/dti_convert_preprocess.sh`

1. DICOM → NIfTI conversion with `dcm2niix`
2. B0 extraction from PA and AP phase-encoding directions
3. `topup` — susceptibility-induced distortion correction
4. Brain extraction with `bet`
5. `eddy` — eddy current and motion correction with outlier replacement (`--repol`)
6. `eddy_quad` — single-subject QC report

### Stage 3A — Fixel-Based Analysis (MRtrix3)
`analysis/FBA/fba_main_pipeline.sh`

Full FBA pipeline following the MRtrix3 documentation with several methodological adaptations:
- Bias field correction run **before** mask creation (prevents holes in brain mask)
- Fixel mask threshold raised from 0.10 → 0.195 (prevents gray matter contamination)
- Intracranial volume included as nuisance regressor in GLM
- Group intensity normalization with FA threshold 0.5

Steps: bias correction → group intensity normalization → response function estimation → FOD estimation → population template → nonlinear registration → fixel correspondence → FC/FDC computation → tractography (20M streamlines) → SIFT (2M) → fixel-fixel connectivity matrix → fixel smoothing → CFE statistics

**Metrics computed:** Fiber Density (FD), log Fiber Cross-Section (log FC), combined FDC

### Stage 3B — DTI / Tract-Based Spatial Statistics (FSL)
`analysis/DTI_TBSS/dti_tbss_main.sh`

1. `dtifit` — tensor fitting, FA map generation
2. `tbss_1_preproc` through `tbss_4_prestats` — standard TBSS pipeline
3. `randomise` with TFCE (`--T2`) — permutation-based nonparametric statistics
4. `tbss_non_FA` — analysis of additional DTI metrics (MD, AD, RD)
5. ROI extraction with `fslstats` on TBSS skeleton using JHU atlas

**Metrics computed:** FA, MD, AD (L1), RD, with skeleton-based group comparison

### Stage 3C — Structural MRI (FreeSurfer)
`analysis/FreeSurfer/freesurfer_recon.sh`

1. `recon-all` — full cortical reconstruction and subcortical segmentation
2. `mris_preproc` — surface-based smoothing and template alignment
3. `mri_glmfit` — vertex-wise GLM with custom contrasts (monolingual vs. multilingual)
4. `mri_glmfit-sim` — Monte Carlo cluster correction

**Output tables:** cortical thickness, surface area, volume (Desikan-Killiany and Destrieux atlases), subcortical volumes, white matter parcellation

### Stage 4 — ROI Extraction
`analysis/ROI/`

Two complementary ROI approaches:
- **DTI ROI** (`roi_dti_extraction.sh`): `fslstats` on TBSS skeleton using JHU fiber tract atlas masks (IFOF, ILF, SLF, UF, corpus callosum)
- **FBA ROI** (`roi_fba_extraction.sh`, `tractseg_fba.sh`): TractSeg automated tract segmentation on population FOD template → conversion to fixel masks → `mrstats` per tract per subject

---

## Key methodological notes

### Why bias field correction before masking
Running `dwibiascorrect ants` before `dwi2mask` prevents signal voids in the center of the brain that result from signal non-uniformity confusing the mask algorithm. The correction was run twice when needed to achieve adequate uniformity.

### Why the fixel mask threshold was raised
The default fixel mask threshold of 0.10 in `fod2fixel` resulted in gray matter voxels being included in the fixel analysis. Raising to 0.195 restricted the mask to genuine white matter fixels while retaining crossing-fiber regions. Always visualize the fixel mask with `mrview` before proceeding.

### Why intracranial volume is included as a nuisance regressor
In pediatric and cross-cultural populations, head size variation is a significant source of individual differences in brain metrics that is not of scientific interest. Including ICV as a covariate in the GLM design matrix removes this confound from the FBA and structural statistics.

### Phase encoding direction
DWI data was acquired with PA (posterior-anterior) as the primary phase encoding direction, with AP (anterior-posterior) as the reverse direction for `topup`. The `datain.txt` file in each subject's directory records the phase encoding parameters for this acquisition.

---

## Group design

The statistical analyses compare two groups:
- **Group ZERO** (control condition) — referenced in `grouping_zero_tbss.txt`
- **Group ONE** (intervention condition) — referenced in `grouping_one_tbss.txt`

Design matrices and contrast files (`design_matrix.txt`, `contrast_matrix.txt`, `files.txt`) are required in the template directory before running fixelcfestats. See the [MRtrix3 documentation](https://mrtrix.readthedocs.io/en/latest/fixel_based_analysis/mt_fibre_density_cross-section.html) for design matrix setup.

---

## Author

**Milly Ciochina, PhD**
Postdoctoral Scholar, UC Davis Center for Mind and Brain (2021–2023)
github.com/lmidriganciochina

---

## License

MIT License. Pipeline code only — no research data is included in this repository.
Raw MRI data from the iLiNS Ghana study is not publicly available due to participant privacy protections.
