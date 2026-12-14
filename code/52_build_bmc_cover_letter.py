# -*- coding: utf-8 -*-
"""Build BMC Public Health cover letter for the NHANES male UI risk-stratification model.

- Fit statement grounded in the journal's chronic-disease epidemiology, biostatistics
  and methods, mental health, and social-determinants scope;
- precedents cited are verified same-journal NHANES articles (Ye 2025, Zhang 2025);
- originality, COI, all-author approval, and public code/data statements retained.
All figures/numbers are frozen verified results; do not edit values here.
"""
import os
from docx import Document
from docx.shared import Pt, Cm
from docx.oxml.ns import qn

PROJ = r"C:\Users\Administrator\Doubao\chats\2026-12-05\new-chat"
OUT = os.path.join(PROJ, "submission_BMC", "02_cover_letter", "Cover_Letter_BMC.docx")

doc = Document()
sec = doc.sections[0]
sec.top_margin = Cm(2.5); sec.bottom_margin = Cm(2.5)
sec.left_margin = Cm(2.5); sec.right_margin = Cm(2.5)
normal = doc.styles["Normal"]
normal.font.name = "Times New Roman"
normal.font.size = Pt(12)
normal.element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
normal.paragraph_format.space_after = Pt(8)

def para(text="", bold=False, size=12, space_after=8):
    p = doc.add_paragraph()
    p.paragraph_format.space_after = Pt(space_after)
    if text:
        r = p.add_run(text)
        r.font.name = "Times New Roman"
        r._element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
        r.font.size = Pt(size); r.font.bold = bold
    return p

para("December 12, 2026", space_after=12)
para("The Editor-in-Chief", space_after=2)
para("BMC Public Health", space_after=12)
para("Dear Editor,", space_after=10)

para("We submit our original research article entitled \u201cA Zero-Cost Risk-"
     "Stratification Tool for Community-Based Screening of Moderate-to-Severe "
     "Urinary Incontinence in US Men Aged 40 Years and Older: Development and "
     "Temporal Validation Using Nationally Representative Data\u201d for consideration in "
     "BMC Public Health.")

para("BMC Public Health publishes chronic-disease epidemiology, biostatistics and "
     "methods, mental health, and social-determinants research using nationally "
     "representative population data. Recent NHANES-based work in the journal has "
     "examined visceral fat in relation to urinary incontinence (UI) severity and early "
     "risk stratification among women [5], and has developed LASSO-to-nomogram "
     "prediction tools for chronic disease risk from nationally representative "
     "NHANES samples [6]. Building on this descriptive and methodological "
     "evidence, our study consolidates identifiable risk markers into a frozen-equation, "
     "temporally validated risk-stratification tool that can be applied in primary-care "
     "and community health assessment without laboratory testing or urodynamic referral.")

para("Most existing incontinence prediction tools derive from surgical or female "
     "cohorts and target postoperative continence rather than prevalent community "
     "symptom severity. Using nationally representative NHANES data, we developed a "
     "parsimonious prediction model for moderate-to-severe UI in community-dwelling "
     "men and evaluated it without retraining in two later-period samples. The "
     "target deployment population\u2014community-dwelling men aged 40 years and "
     "older\u2014has been systematically underserved by UI screening tools, and the model "
     "moves beyond cross-sectional association and random-split validation to a "
     "temporally validated, zero-cost screening instrument with a supplementary "
     "pre-pandemic holdout and an outcome-misclassification simulation.")

para("BMC Public Health has published NHANES-derived risk prediction models, such as "
     "the depression-risk model for adults with hypertension (Wen et al., BMC Public "
     "Health 2025;25:98), and laboratory-less nomograms designed for resource-limited "
     "settings (Li et al., BMC Public Health 2025;25:1204). Our study sits at the "
     "intersection of these two lines: a temporally validated, laboratory-free, "
     "questionnaire- and anthropometry-based risk-stratification tool for "
     "community-dwelling men with UI, a population that currently has no established "
     "community screening pathway.")

para("The strengths of the work are as follows. First, the model was evaluated across "
     "three time periods: a 2007\u20132012 derivation cohort, a 2013\u20132018 temporal "
     "validation cohort, and a supplementary pre-pandemic holdout spanning 2017\u2013March "
     "2020. The derivation intercept and coefficients were frozen before validation; no "
     "variable reselection or coefficient retraining was performed in later samples. "
     "Second, discrimination and a full calibration framework were reported, including "
     "calibration slope and intercept, Brier score, Brier skill score, expected/observed "
     "ratio, maximum calibration error, and the integrated calibration index, with "
     "bootstrap 95% confidence intervals. Third, clinical utility was quantified by "
     "decision-curve analysis with numbers evaluated, missed, and avoided per 1,000 "
     "men; added value beyond age alone was quantified by NRI and IDI.")

para("The validation AUC was 0.803 (95% CI 0.784\u20130.823) with a calibration slope of "
     "0.963, and discrimination remained stable in the pre-pandemic holdout "
     "(AUC 0.790, slope 0.959). A parsimonious version requiring only age, "
     "race/ethnicity, BMI, and PHQ-9-defined depression achieved a validation AUC of 0.799, "
     "within 0.004 of the full model. At a 10% primary-care referral threshold, applying "
     "this version to 1,000 men would refer 216 for further assessment, avoid 784 "
     "unnecessary evaluations, and miss 31.3 moderate-to-severe UI events. Results "
     "were consistent between complete-case and multiple-imputation analyses, and the "
     "study followed TRIPOD+AI and STROBE reporting guidance, with risk of bias "
     "assessed against PROBAST+AI.")

para("The validation is temporal within the NHANES frame rather than an independent "
     "external cohort; this limitation, and its implications for community deployment, "
     "are stated explicitly in the Discussion.")

para("The manuscript is original, has not been published elsewhere in any form, and "
     "is not under simultaneous consideration by another journal; no related "
     "manuscript derived from the same dataset is under review elsewhere. All authors "
     "have approved the submission and declare no competing interests. The NHANES "
     "datasets are publicly available, and the analysis code and variable mapping "
     "dictionary are archived in a public repository "
     "(https://github.com/tyx52128/NHANES-UI-prediction-model/releases/"
     "tag/v1.0.0).")

para("Thank you for considering our manuscript. We look forward to your feedback.",
     space_after=14)

para("Sincerely,", space_after=10)
para("Yaxiong Tang, MMed", space_after=2)
para("Department of Urology, The First People\u2019s Hospital of Neijiang", space_after=2)
para("Neijiang, Sichuan 641000, China", space_after=2)
para("Email: 22974530@qq.com; ORCID: 0009-0000-4374-9642", space_after=2)
para("On behalf of all coauthors: Yun Tan, Cheng Ren", space_after=2)

doc.save(OUT)
print("saved:", OUT)
