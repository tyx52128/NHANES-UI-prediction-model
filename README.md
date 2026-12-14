# Reproducibility Package — NHANES Male Moderate-to-Severe UI Prediction Model

## Study
A zero-cost risk-stratification tool for community-based screening of moderate-to-severe urinary incontinence in community-dwelling US men aged 40 years and older, developed and temporally validated on NHANES 2007–2018, with a pre-pandemic 2017–March 2020 extension holdout. The 2013–2018 cohort is a within-source temporal validation within the NHANES frame, not an independent external cohort.

## Data source
- Public-use NHANES files are downloaded from the National Center for Health Statistics:
  https://wwwn.cdc.gov/nchs/nhanes/
- Development cycles: 2007–2008, 2009–2010, 2011–2012.
- Temporal validation cycles: 2013–2014, 2015–2016, 2017–2018.
- Pre-pandemic holdout: pooled 2017–March 2020 file.
- Raw NHANES XPT files are **not** redistributed in this package; download them from the URL above using the variable mapping in the scripts.

## Environment
- R 4.6.2; R packages: survey, pROC, rms, glmnet, mice, tableone, haven, ggplot2, dplyr.
- Python 3 with python-docx (manuscript builder only; all statistics are computed in R).

## Reproduction order
1. `code/00_check_files.R` – verify downloaded files and variables.
2. `code/01_check_variables.R` – variable availability and coding checks.
3. `code/02_modules1_4.R` onward – cohort construction, variable derivation, missingness audit.
4. `code/05_module5_table1.R` – weighted baseline Table 1.
5. `code/09_module6_model.R` – LASSO screening and refit multivariable logistic model.
6. `code/10_module7_validation.R` – frozen-equation temporal validation.
7. `code/11_vif_check.R`, `code/12_module8_sensitivity.R` – collinearity and sensitivity suite.
8. `code/13_module9_figures.R` – flow diagram, calibration curves, DCA, RCS plot.
9. `code/41_inspect_nomogram.R` – build the rms nomogram object; `code/42_fig2_nomogram_ggplot.R` – render the ggplot Fig. 2 nomogram (categorical labels fixed).
10. `code/14_module10_tables.R` onward – final tables, NRI/IDI, holdout extension, subgroup and coefficient comparisons; `code/34_holdout_extension.R` redraws the three-cohort Fig. 3 and Fig. 4.
11. `code/50_build_bmc_manuscript.py` – assembles the BMC Public Health Word manuscript from the archived result tables.
12. `code/43_misclassification_simulation.R` – 100-replicate outcome-misclassification simulation under a false-negative-only scenario and a symmetric non-differential scenario; archived in `output/misclassification_summary.csv` and `output/misclassification_replicates.csv`.
13. `code/51_build_bmc_supplementary.py` – assemble the Additional file supplementary CSV tables and the TRIPOD+AI/STROBE checklist crosswalk.
14. `code/52_build_bmc_cover_letter.py` – assemble the BMC submission cover letter.

## Cohort definitions
- Eligible: men aged ≥20 years, MEC-examined, with valid MEC examination weight and recorded UI frequency/leakage responses.
- Excluded: women, participants <20 years, those without an examination weight, and those missing predictors or outcome.
- Complete-case main analysis: derivation 6,759 (398 events); validation 6,388 (510 events).
- Holdout: pooled 4,135 men (409 events); complete-case 3,280 (328 events).

## Frozen full-model equation
```
logit(P) = −7.8153
  + 0.0647·Age
  − 0.1274·MA − 0.1349·OH + 0.5501·NHB + 0.0493·Other/MR
  − 0.0409·PIR + 0.0354·BMI
  + 0.1810·Hypertension + 0.0397·Diabetes + 0.3017·Stroke
  + 1.4411·Depression
```
Race reference: Non-Hispanic White (NHW). MA, Mexican American; OH, Other Hispanic; NHB, Non-Hispanic Black; Other/MR, Other/Multiracial.

## Output inventory (`output/`)
- `tables/` – final Tables 1–7; supplementary CSV sources: AdditionalFile1_regression_OR, AdditionalFile2_sensitivity_analyses, AdditionalFile3_subgroup_interactions, AdditionalFile6_performance_metrics, AdditionalFile7_model_ladder, AdditionalFile8_NRI_IDI, AdditionalFile9_subgroup_AUC, AdditionalFile10_DCA_thresholds.
- `opt_model_coefficients.csv`, `opt_score_card.csv`, `opt_score_lookup.csv` – frozen coefficients and nomogram scoring.
- `opt_calibration.csv`, `opt_ladder.csv`, `opt_subgroup.csv`, `opt_dca_threshold.csv` – performance, model ladder, subgroup AUCs, DCA thresholds.
- `holdout_performance.csv`, `holdout_sensitivity.csv`, `holdout_report.txt` – pre-pandemic holdout results.
- `misclassification_summary.csv`, `misclassification_replicates.csv`, `module11_misclassification_report.txt` – outcome label-flip sensitivity simulation (AUC and OR attenuation, two scenarios).
- `*.rds` – archived fitted objects and bootstrap results used to rebuild the manuscript tables.
- `figures/` – Fig. 1–5 exported vector PDF and 600-dpi PNG; 600-dpi RGB LZW-compressed TIFF submission versions are packaged separately in the journal submission bundle.

## Contact
Yaxiong Tang, Department of Urology, Neijiang First People's Hospital, Neijiang, Sichuan, China.
Email: 22974530@qq.com

## License
Code and analysis scripts are released for academic reproducibility. NHANES data remain subject to NCHS data-use policies.
