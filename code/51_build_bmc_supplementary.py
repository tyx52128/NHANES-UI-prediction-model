# -*- coding: utf-8 -*-
"""Build supplementary material for the BMC Public Health submission.

Outputs:
  1. SI source spreadsheets (CSV) for Additional files 1, 2, 3, 6, 7, 8, 9, 10,
     mirrored to repo_package/output/tables and submission_BMC/04_supplementary.
  2. One combined Supplementary Information Word document embedding the
     Additional file 4 flow diagram, Additional file 5 spline figure, the
     Additional files 1/2/3/6/7/8/9/10 tables, and the TRIPOD+AI / STROBE checklists.

Additional files are numbered in order of first citation in the manuscript.
All numbers are taken from frozen verified outputs; do not edit values here.
"""
import os
import csv

from docx import Document
from docx.shared import Pt, Cm, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.oxml.ns import qn
from docx.oxml import OxmlElement

PROJ = r"C:\Users\Administrator\Doubao\chats\2026-12-05\new-chat"
REPO_T = os.path.join(PROJ, "repo_package", "output", "tables")
SUB_SUP = os.path.join(PROJ, "submission_BMC", "04_supplementary")
os.makedirs(REPO_T, exist_ok=True)
os.makedirs(SUB_SUP, exist_ok=True)

# ------------------------------------------------------------------ data
AF7_HEADER = ["Model", "Variables", "AUC derivation", "AUC validation",
              "\u0394AUC validation vs age-only"]
AF7_ROWS = [
    ["M0 age", "Age", "0.766", "0.782", "0.000"],
    ["M1 demo", "Age, race, PIR", "0.778", "0.788", "0.006"],
    ["M2 body", "Age, race, PIR, BMI", "0.785", "0.788", "0.006"],
    ["M3 full", "Age, race, PIR, BMI, hypertension, diabetes, stroke, depression",
     "0.806", "0.803", "0.021"],
    ["P1 simple", "Age, BMI, depression", "0.796", "0.797", "0.015"],
    ["P2 parsimonious", "Age, race, BMI, depression", "0.804", "0.799", "0.017"],
]

AF8_HEADER = ["Comparison", "IDI", "NRI", "Up events", "Down events",
              "Up non-events", "Down non-events"]
AF8_ROWS = [
    ["Full model vs age-only (M3 vs M0)", "0.030 (0.022\u20130.038)", "0.496 (0.414\u20130.575)",
     "0.498 (0.458\u20130.536)", "0.502 (0.464\u20130.542)", "0.250 (0.240\u20130.261)",
     "0.750 (0.739\u20130.760)"],
    ["Parsimonious P2 vs full (P2 vs M3)", "-0.002 (-0.004\u2013-0.001)",
     "-0.127 (-0.210\u2013-0.034)", "0.467 (0.426\u20130.511)", "0.533 (0.489\u20130.574)",
     "0.530 (0.515\u20130.544)", "0.470 (0.456\u20130.485)"],
]

AF2_HEADER = ["Analysis", "n", "Events", "AUC", "Key result"]
AF2_ROWS = [
    ["Complete-case main model", "6,759", "398", "0.806",
     "Age, NHB, BMI, depression significant"],
    ["MICE m = 20 (Rubin pooled)", "\u2014", "\u2014", "0.804 (0.803\u20130.806)",
     "OR directions consistent; stroke 1.58, P = 0.006"],
    ["Exclude DIQ code 3 (prediabetes)", "6,620", "384", "0.804",
     "Diabetes OR 1.048 (0.797\u20131.368), null unchanged"],
    ["Alternative ISI mapping", "6,759", "398", "0.806", "Key OR identical"],
    ["Outcome ISI \u22658", "6,759", "81", "0.840",
     "Age 1.073, NHB 1.903, depression 7.009; BMI null"],
    ["Restricted \u226540 refit", "4,448 / 4,275", "373 / 485", "0.742",
     "Slope 0.908, intercept 0.112, O/E 1.28, Brier 0.094; depression 4.50, "
     "NHB 1.87, BMI 1.041, age 1.070"],
    ["Validation recalibration", "6,388", "510", "0.803",
     "Brier 0.0666 \u2192 0.0661; minimal improvement"],
    ["Subgroup interactions (BH FDR)", "\u2014", "19 tests", "\u2014",
     "No interaction FDR <0.05"],
    ["Simulation: 10% false-negative flip", "6,759", "360", "0.805 (0.797\u20130.810)",
     "Key ORs retained 97.5\u2013100%; depression 4.121, NHB 1.690, age 1.066"],
    ["Simulation: 10% symmetric non-differential flip", "6,759", "994",
     "0.612 (0.594\u20130.628)",
     "Attenuation toward null; depression 1.744, NHB 1.163, age 1.019"],
]

AF3_HEADER = ["Modifier", "Interaction term", "P", "FDR (BH)"]
AF3_ROWS = [
    ["Age band", "Age \u00d7 40\u201359", "0.312", "0.985"],
    ["Age band", "Age \u00d7 \u226560", "0.719", "0.985"],
    ["Age band", "Depression \u00d7 40\u201359", "0.559", "0.985"],
    ["Age band", "Depression \u00d7 \u226560", "0.536", "0.985"],
    ["Race/ethnicity", "Age \u00d7 Mexican American", "0.496", "0.985"],
    ["Race/ethnicity", "Age \u00d7 Other Hispanic", "0.690", "0.985"],
    ["Race/ethnicity", "Age \u00d7 Non-Hispanic Black", "0.816", "0.985"],
    ["Race/ethnicity", "Age \u00d7 Other/Multiracial", "0.301", "0.985"],
    ["Race/ethnicity", "Depression \u00d7 Mexican American", "0.385", "0.985"],
    ["Race/ethnicity", "Depression \u00d7 Other Hispanic", "0.647", "0.985"],
    ["Race/ethnicity", "Depression \u00d7 Non-Hispanic Black", "0.859", "0.985"],
    ["Race/ethnicity", "Depression \u00d7 Other/Multiracial", "0.774", "0.985"],
    ["BMI category", "Age \u00d7 BMI 25\u201329.9", "0.934", "0.985"],
    ["BMI category", "Age \u00d7 BMI \u226530", "0.166", "0.985"],
    ["BMI category", "Depression \u00d7 BMI 25\u201329.9", "0.903", "0.985"],
    ["BMI category", "Depression \u00d7 BMI \u226530", "0.985", "0.985"],
    ["Diabetes", "Age \u00d7 diabetes", "0.900", "0.985"],
    ["Diabetes", "Diabetes \u00d7 depression", "0.501", "0.985"],
    ["Depression", "Age \u00d7 depression", "0.781", "0.985"],
]

AF6_PERF_HEADER = ["Metric", "Derivation", "Validation"]
AF6_PERF_ROWS = [
    ["AUC, apparent", "0.806", "0.803 (0.784\u20130.823)"],
    ["AUC, bootstrap optimism-corrected", "0.800", "\u2014"],
    ["Calibration slope (95% CI)", "1.000 (apparent)", "0.963 (0.872\u20131.054)"],
    ["Calibration slope, bootstrap-corrected", "0.973", "\u2014"],
    ["Calibration intercept (95% CI)", "\u2014", "0.218 (\u22120.009\u20130.444)"],
    ["Observed/expected ratio", "1.000", "1.283"],
    ["Brier score", "0.0508", "0.0666"],
    ["Brier skill score", "0.084", "0.093"],
    ["Emax", "0.1250", "0.2453"],
    ["ICI", "0.00009", "0.00090"],
    ["Hosmer\u2013Lemeshow test", "\u2014", "\u03c7\u00b2 = 63.31, P < 0.001"],
]

AF9_SUB_HEADER = ["Subgroup", "Level", "n", "Events", "AUC"]
AF9_SUB_ROWS = [
    ["Age band", "20\u201339", "2,113", "25", "0.505"],
    ["Age band", "40\u201359", "2,056", "97", "0.724"],
    ["Age band", "\u226560", "2,219", "388", "0.644"],
    ["Race/ethnicity", "Non-Hispanic White", "2,552", "248", "0.797"],
    ["Race/ethnicity", "Mexican American", "892", "55", "0.823"],
    ["Race/ethnicity", "Other Hispanic", "591", "44", "0.756"],
    ["Race/ethnicity", "Non-Hispanic Black", "1,352", "130", "0.787"],
    ["Race/ethnicity", "Other/Multiracial", "1,001", "33", "0.798"],
    ["Diabetes", "No", "5,388", "339", "0.809"],
    ["Diabetes", "Yes", "1,000", "171", "0.688"],
    ["Hypertension", "No", "4,027", "198", "0.802"],
    ["Hypertension", "Yes", "2,361", "312", "0.738"],
    ["Depression", "No", "5,973", "429", "0.798"],
    ["Depression", "Yes", "415", "81", "0.740"],
]

AF10_DCA_HEADER = ["Cohort", "Threshold", "NB model", "NB treat-all", "NB diff",
                  "Evaluated/1000", "Missed/1000", "Avoided/1000"]
AF10_DCA_ROWS = [
    ["Derivation", "6%", "0.0274", "\u22120.0012", "0.0286", "332", "13.2", "668"],
    ["Derivation", "10%", "0.0176", "\u22120.0457", "0.0633", "212", "21.9", "788"],
    ["Derivation", "15%", "0.0073", "\u22120.1072", "0.1145", "103", "37.3", "897"],
    ["Derivation", "20%", "0.0026", "\u22120.1764", "0.1790", "43", "48.1", "957"],
    ["Validation", "6%", "0.0448", "0.0211", "0.0237", "344", "17.1", "656"],
    ["Validation", "10%", "0.0299", "\u22120.0224", "0.0523", "216", "31.3", "784"],
    ["Validation", "15%", "0.0155", "\u22120.0825", "0.0980", "109", "50.3", "891"],
    ["Validation", "20%", "0.0084", "\u22120.1502", "0.1586", "51", "62.9", "949"],
]

AF1_REG_HEADER = ["Predictor", "OR (complete case)", "95% CI", "P", "MICE OR"]
AF1_REG_ROWS = [
    ["Age, per year", "1.067", "1.058\u20131.076", "<0.001", "1.065"],
    ["Mexican American (vs NHW)", "0.880", "0.591\u20131.279", "0.516", "0.945"],
    ["Other Hispanic (vs NHW)", "0.874", "0.553\u20131.331", "0.546", "0.903"],
    ["Non-Hispanic Black (vs NHW)", "1.733", "1.335\u20132.244", "<0.001", "1.604"],
    ["Other/Multiracial (vs NHW)", "1.051", "0.629\u20131.675", "0.843", "0.934"],
    ["PIR, per unit", "0.960", "0.893\u20131.031", "0.261", "0.958"],
    ["BMI, per kg/m\u00b2", "1.036", "1.018\u20131.054", "<0.001", "1.035"],
    ["Hypertension", "1.198", "0.951\u20131.512", "0.126", "1.210"],
    ["Diabetes", "1.040", "0.793\u20131.354", "0.771", "0.992"],
    ["Stroke", "1.352", "0.926\u20131.937", "0.108", "1.583"],
    ["Depression (PHQ-9 \u226510)", "4.225", "3.066\u20135.774", "<0.001", "4.317"],
]

# ------------------------------------------------------------------ CSVs
def write_csv(name, header, rows):
    for folder in (REPO_T, SUB_SUP):
        with open(os.path.join(folder, name), "w", newline="",
                  encoding="utf-8-sig") as f:
            w = csv.writer(f)
            w.writerow(header)
            w.writerows(rows)

write_csv("AdditionalFile1_regression_OR.csv", AF1_REG_HEADER, AF1_REG_ROWS)
write_csv("AdditionalFile2_sensitivity_analyses.csv", AF2_HEADER, AF2_ROWS)
write_csv("AdditionalFile3_subgroup_interactions.csv", AF3_HEADER, AF3_ROWS)
write_csv("AdditionalFile6_performance_metrics.csv", AF6_PERF_HEADER, AF6_PERF_ROWS)
write_csv("AdditionalFile7_model_ladder.csv", AF7_HEADER, AF7_ROWS)
write_csv("AdditionalFile8_NRI_IDI.csv", AF8_HEADER, AF8_ROWS)
write_csv("AdditionalFile9_subgroup_AUC.csv", AF9_SUB_HEADER, AF9_SUB_ROWS)
write_csv("AdditionalFile10_DCA_thresholds.csv", AF10_DCA_HEADER, AF10_DCA_ROWS)

# ------------------------------------------------------------------ DOCX
doc = Document()
sec = doc.sections[0]
sec.top_margin = Cm(2.0); sec.bottom_margin = Cm(2.0)
sec.left_margin = Cm(2.0); sec.right_margin = Cm(2.0)

normal = doc.styles["Normal"]
normal.font.name = "Times New Roman"
normal.font.size = Pt(10.5)
normal.element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
normal.paragraph_format.space_after = Pt(6)
normal.paragraph_format.line_spacing = 1.3

def _set_run(run, size=10.5, bold=False, italic=False):
    run.font.name = "Times New Roman"
    run._element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
    run.font.size = Pt(size)
    run.font.bold = bold
    run.font.italic = italic
    run.font.color.rgb = RGBColor(0, 0, 0)

def para(text, size=10.5, bold=False, italic=False, align=None,
         space_after=6, space_before=0):
    p = doc.add_paragraph()
    if align is not None:
        p.alignment = align
    p.paragraph_format.space_after = Pt(space_after)
    p.paragraph_format.space_before = Pt(space_before)
    if text:
        r = p.add_run(text)
        _set_run(r, size=size, bold=bold, italic=italic)
    return p

def af_heading(text):
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(10)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(text)
    _set_run(r, size=12, bold=True)
    return p

def _set_cell_border(cell, **kwargs):
    tcPr = cell._tc.get_or_add_tcPr()
    tcBorders = tcPr.find(qn("w:tcBorders"))
    if tcBorders is None:
        tcBorders = OxmlElement("w:tcBorders"); tcPr.append(tcBorders)
    for edge in ("top", "bottom", "left", "right"):
        if edge in kwargs:
            spec = kwargs[edge]
            el = tcBorders.find(qn(f"w:{edge}"))
            if el is None:
                el = OxmlElement(f"w:{edge}"); tcBorders.append(el)
            if spec is None:
                el.set(qn("w:val"), "nil")
            else:
                el.set(qn("w:val"), "single"); el.set(qn("w:sz"), str(spec))
                el.set(qn("w:space"), "0"); el.set(qn("w:color"), "000000")

def make_table(headers, rows, widths, font_size=9.5):
    t = doc.add_table(rows=1, cols=len(headers))
    t.alignment = WD_TABLE_ALIGNMENT.CENTER
    t.autofit = False
    hdr_trPr = t.rows[0]._tr.get_or_add_trPr()
    th = OxmlElement("w:tblHeader"); th.set(qn("w:val"), "true")
    hdr_trPr.append(th)
    for row in t.rows:
        for cell in row.cells:
            _set_cell_border(cell, top=None, bottom=None, left=None, right=None)
    hdr = t.rows[0].cells
    for j, h in enumerate(headers):
        hdr[j].text = ""
        p = hdr[j].paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        r = p.add_run(h)
        _set_run(r, size=font_size, bold=True)
        _set_cell_border(hdr[j], top=12, bottom=6)
    for ri, row in enumerate(rows):
        cells = t.add_row().cells
        for j, val in enumerate(row):
            cells[j].text = ""
            p = cells[j].paragraphs[0]
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER if j > 0 else WD_ALIGN_PARAGRAPH.LEFT
            r = p.add_run(str(val))
            _set_run(r, size=font_size)
        if ri == len(rows) - 1:
            for c in cells:
                _set_cell_border(c, bottom=12)
    if widths:
        for j, w in enumerate(widths):
            for row in t.rows:
                row.cells[j].width = Cm(w)
    doc.add_paragraph().paragraph_format.space_after = Pt(2)
    return t

# ---- cover / identification block
para("Supplementary Information", size=14, bold=True,
     align=WD_ALIGN_PARAGRAPH.CENTER, space_after=8)
para("A Zero-Cost Risk-Stratification Tool for Community-Based Screening of "
     "Moderate-to-Severe Urinary Incontinence in US Men Aged 40 Years and Older: "
     "Development and Temporal Validation Using Nationally Representative Data",
     size=10.5, align=WD_ALIGN_PARAGRAPH.CENTER, space_after=6)
para("This file combines Additional files 1\u201310 referenced in the manuscript. "
     "Additional files 1, 2, 3, 6, 7, 8, 9, and 10 are also supplied as CSV "
     "source spreadsheets.", size=9.5, italic=True, space_after=6)

# ---- Additional file 1: regression odds ratios
af_heading("Additional file 1")
para("Complete-case and MICE-pooled regression odds ratios in the derivation cohort. "
     "NHW, Non-Hispanic White reference; OR, odds ratio; MICE, multiple imputation by "
     "chained equations (m = 20, Rubin pooled).")
make_table(AF1_REG_HEADER, AF1_REG_ROWS, [4.6, 2.6, 2.4, 1.6, 2.0])

# ---- Additional file 2: sensitivity analyses
doc.add_page_break()
af_heading("Additional file 2")
para("Sensitivity analyses and outcome-misclassification simulation.")
make_table(AF2_HEADER, AF2_ROWS, [3.6, 1.7, 1.5, 2.6, 8.0])

# ---- Additional file 3: interactions + checklists
doc.add_page_break()
af_heading("Additional file 3")
para("Subgroup interaction tests (Wald interaction terms, Benjamini\u2013Hochberg "
     "FDR), completed TRIPOD+AI and STROBE checklists, and the PROBAST+AI "
     "risk-of-bias and applicability assessment.")
make_table(AF3_HEADER, AF3_ROWS, [2.8, 8.6, 3.0, 3.0])
para("No interaction term reached FDR <0.05.", size=9.5, italic=True)

# ---- TRIPOD+AI checklist
para("A. TRIPOD+AI statement (Collins GS, et al. BMJ. 2024;385:e078378)",
     size=11, bold=True, space_before=8)
TRIPOD = [
    ["1", "Title", "Identify the study as developing/evaluating a multivariable prediction model, target population, and outcome",
     "Title page; Abstract", "Reported"],
    ["2", "Abstract", "Structured abstract covering objective, methods, results, conclusion",
     "Abstract (Background, Methods, Results, Conclusions)", "Reported"],
    ["3a", "Background", "Healthcare context (diagnostic/prognostic), rationale, references to existing models",
     "Background", "Reported"],
    ["3b", "Target population and purpose", "Target population, intended purpose in care pathway, intended users",
     "Background; Methods \u2013 Study population; Discussion \u2013 deployment", "Reported"],
    ["3c", "Sociodemographic inequalities", "Known health inequalities between sociodemographic groups",
     "Background (racial disparities); Discussion (race/ethnicity)", "Reported"],
    ["4", "Objectives", "Specify objectives, including development and/or validation",
     "Abstract; Methods; Conclusions", "Reported"],
    ["5a", "Data sources", "Separate sources for development and evaluation datasets, rationale, representativeness",
     "Methods \u2013 Study design and data source; Study population", "Reported"],
    ["5b", "Dates of data collection", "Start/end of participant accrual; follow-up end date",
     "Methods \u2013 Study design (2007\u20132018; holdout 2017\u2013March 2020)", "Reported"],
    ["6a", "Setting", "Study setting (primary/secondary care, general population), centres",
     "Methods \u2013 Study population (community-dwelling US men)", "Reported"],
    ["6b", "Eligibility criteria", "Eligibility criteria for participants",
     "Methods \u2013 Study population; Additional file 4", "Reported"],
    ["6c", "Treatments received", "Treatments received and how handled",
     "NA: survey dataset contains no treatment variable", "NA"],
    ["7", "Data preparation", "Pre-processing and quality checking, consistency across groups",
     "Methods \u2013 Predictors; Statistical analysis", "Reported"],
    ["8a", "Outcome definition", "Outcome and time horizon, how/when assessed, rationale",
     "Methods \u2013 Outcome definition", "Reported"],
    ["8b", "Outcome assessors", "Qualifications/demographics of subjective outcome assessors",
     "NA: outcome is self-reported via standardized NHANES questionnaire; assessor qualifications not applicable", "NA"],
    ["8c", "Outcome blinding", "Actions to blind outcome assessment",
     "NA: self-reported survey; no assessor blinding process", "NA"],
    ["9a", "Initial predictors", "Choice of initial predictors and any pre-selection",
     "Methods \u2013 Predictors; Model development (LASSO selection)", "Reported"],
    ["9b", "Predictor definition", "Define all predictors, how/when measured, blinding",
     "Methods \u2013 Predictors", "Reported"],
    ["9c", "Predictor assessors", "Qualifications/demographics of predictor assessors",
     "NA: predictors from standardized NHANES examination/questionnaire", "NA"],
    ["10", "Sample size", "How study size was arrived at; sufficiency; sample size calculation",
     "Methods \u2013 Sample size; pmsampsize events and EPV reported", "Reported"],
    ["11", "Missing data", "How missing data were handled; reasons for omitting data",
     "Methods \u2013 Missing data; MICE m = 20 (Rubin pooled)", "Reported"],
    ["12a", "Data partition", "How data were used for development/evaluation; partitioning",
     "Methods \u2013 Study design; Temporal validation and holdout evaluation", "Reported"],
    ["12b", "Predictor handling", "Functional form, rescaling, transformation, standardization",
     "Methods \u2013 Statistical analysis; restricted cubic spline for age; predictor scaling", "Reported"],
    ["12c", "Model building", "Model type, rationale, building steps, tuning, internal validation",
     "Methods \u2013 Model development; bootstrap optimism correction", "Reported"],
    ["12d", "Heterogeneity across clusters", "Handling/quantifying parameter and performance heterogeneity across clusters",
     "Single NHANES frame; subgroup and holdout evaluation reported; no cluster structure", "Reported (limited)"],
    ["12e", "Performance measures", "Measures/plots for discrimination, calibration, clinical utility; model comparison",
     "Methods \u2013 Statistical analysis; Results; Fig. 2, Fig. 3; Additional files 6, 9, and 10", "Reported"],
    ["12f", "Model updating", "Any recalibration arising from evaluation, overall or by group",
     "Results \u2013 Sensitivity analyses; Discussion (local intercept recalibration before deployment)", "Reported"],
    ["12g", "Prediction calculation", "How predictions were calculated (formula, code, object)",
     "Frozen equation in Results; nomogram Fig. 1; archived analysis code", "Reported"],
    ["13", "Class imbalance", "Class imbalance methods and subsequent recalibration",
     "NA: no resampling/weighting for imbalance; outcome prevalence and events reported", "NA"],
    ["14", "Fairness", "Approaches to address model fairness and rationale",
     "Subgroup performance Additional file 9; interaction tests Additional file 3; Discussion race/ethnicity", "Reported"],
    ["15", "Model output", "Model output (probability/classification); thresholds and rationale",
     "Predicted probability output; DCA thresholds Fig. 3 and Additional file 10", "Reported"],
    ["16", "Development vs evaluation data", "Differences in setting, eligibility, outcome, predictors",
     "Methods; Results \u2013 Participants; Discussion limitations", "Reported"],
    ["17", "Ethical approval", "IRB/ethics committee; informed consent or waiver",
     "Declarations \u2013 Ethics approval and consent to participate", "Reported"],
    ["18a", "Funding", "Funding source and role of funders",
     "Declarations \u2013 Funding", "Reported"],
    ["18b", "Conflicts of interest", "Conflicts and financial disclosures for all authors",
     "Declarations \u2013 Competing interests", "Reported"],
    ["18c", "Protocol", "Where protocol can be accessed, or state none prepared",
     "No separate protocol prepared; analysis code archived", "Reported"],
    ["18d", "Registration", "Study registration name/number, or state not registered",
     "Secondary analysis of public NHANES data; not registered", "Reported"],
    ["18e", "Data sharing", "Availability of study data",
     "Availability of data and materials (NCHS NHANES public download)", "Reported"],
    ["18f", "Code sharing", "Availability of analytical code",
     "Availability of data and materials; code and variable dictionary archived in public repository", "Reported"],
    ["19", "Patient and public involvement", "Patient/public involvement in design, conduct, reporting, or state none",
     "No patient or public involvement", "Reported"],
    ["20a", "Participant flow", "Flow through study; numbers with/without outcome; follow-up",
     "Results \u2013 Participants; Additional file 4", "Reported"],
    ["20b", "Baseline characteristics", "Characteristics by source/setting; dates, predictors, treatments, events, missing data",
     "Table 1; Results \u2013 Participants", "Reported"],
    ["20c", "Evaluation vs development distribution", "Comparison of predictor/outcome distribution between evaluation and development",
     "Table 1; subgroup Additional file 9", "Reported"],
    ["21", "Participants and events per analysis", "Participants and outcome events in each analysis",
     "Results; Table 1; pre-pandemic holdout", "Reported"],
    ["22", "Model specification", "Full model details (formula/code) allowing prediction in new individuals",
     "Frozen equation in Results; archived code and model object", "Reported"],
    ["23a", "Performance estimates", "Performance estimates with CIs, including key subgroups",
     "Additional file 6; Additional file 9; Fig. 2", "Reported"],
    ["23b", "Cluster heterogeneity", "Heterogeneity in performance across clusters",
     "NA: single survey frame; subgroup interaction results in Additional file 3", "NA"],
    ["24", "Model updating", "Results of any updating, updated model and subsequent performance",
     "Recalibration sensitivity analysis; Discussion", "Reported"],
    ["25", "Interpretation", "Overall interpretation, fairness in context of objectives and prior studies",
     "Discussion", "Reported"],
    ["26", "Limitations", "Limitations, effects on bias, uncertainty, generalizability",
     "Discussion \u2013 limitations paragraph", "Reported"],
    ["27a", "Handling poor inputs", "How poor-quality or unavailable predictor values should be handled",
     "Discussion \u2013 deployment; missing data methods", "Reported"],
    ["27b", "User interaction and expertise", "Required user interaction and level of expertise",
     "Discussion \u2013 parsimonious P2 deployment; PHQ-9 in waiting room", "Reported"],
    ["27c", "Next steps", "Future research for applicability and generalizability",
     "Discussion \u2013 next steps; prospective replication in an independent cohort", "Reported"],
]
make_table(["Item", "Section/topic", "Checklist item (abridged)", "Reporting location", "Status"],
           TRIPOD, [1.4, 2.8, 5.2, 5.4, 2.6], font_size=9)

# ---- STROBE checklist
doc.add_page_break()
para("B. STROBE statement (von Elm E, et al. PLoS Med. 2007;4(10):e297)",
     size=11, bold=True, space_before=8)
STROBE = [
    ["1", "Title and abstract", "Title/abstract indicate observational study design", "Title page; Abstract", "Reported"],
    ["2", "Background/rationale", "Scientific background and rationale", "Background", "Reported"],
    ["3", "Objectives", "Objectives, including hypotheses", "Abstract; Methods; Conclusions", "Reported"],
    ["4", "Study design", "Key elements of study design", "Methods \u2013 Study design and data source", "Reported"],
    ["5", "Setting", "Study setting (location, periods)", "Methods \u2013 Study population; data cycles", "Reported"],
    ["6", "Participants", "Cohort/eligibility, recruitment and follow-up", "Methods \u2013 Study population; Additional file 4", "Reported"],
    ["7", "Variables", "Outcome, predictors, confounders, effect modifiers", "Methods \u2013 Outcome definition; Predictors", "Reported"],
    ["8", "Data sources/measurement", "Data sources and measurement definitions", "Methods \u2013 Predictors; Study design", "Reported"],
    ["9", "Bias", "Potential sources of bias and steps to address", "Methods \u2013 Sensitivity analyses; Discussion", "Reported"],
    ["10", "Study size", "How study size was determined", "Methods \u2013 Sample size", "Reported"],
    ["11", "Quantitative variables", "Handling of quantitative variables in analysis", "Methods \u2013 Statistical analysis; RCS age", "Reported"],
    ["12", "Statistical methods", "Statistical methods, subgroup and sensitivity analyses", "Methods \u2013 Statistical analysis; Sensitivity analyses", "Reported"],
    ["13", "Participants", "Numbers at each stage; loss of participants", "Results \u2013 Participants; Additional file 4", "Reported"],
    ["14", "Descriptive data", "Baseline characteristics and missing data", "Table 1; Results \u2013 Participants", "Reported"],
    ["15", "Outcome data", "Number of outcome events per cohort", "Results \u2013 Participants; Table 1", "Reported"],
    ["16", "Main results", "Unadjusted/adjusted estimates with CIs", "Additional file 1; Additional file 6", "Reported"],
    ["17", "Other analyses", "Subgroup, interaction and other analyses performed", "Additional file 9; Additional file 3", "Reported"],
    ["18", "Key results", "Summary of key results with reference to study objectives", "Discussion; Conclusions", "Reported"],
    ["19", "Limitations", "Limitations, sources of potential bias or imprecision", "Discussion \u2013 limitations", "Reported"],
    ["20", "Generalizability", "External validity/generalizability of results", "Discussion \u2013 validation hierarchy; limitations", "Reported"],
    ["21", "Interpretation", "Interpretation consistent with data, balancing risks", "Discussion", "Reported"],
    ["22", "Funding", "Source of funding and role of funders", "Declarations \u2013 Funding", "Reported"],
]
make_table(["Item", "Topic", "Checklist item", "Reporting location", "Status"],
           STROBE, [1.4, 2.8, 5.0, 5.6, 2.6], font_size=9)

# ---- PROBAST+AI risk-of-bias and applicability assessment
doc.add_page_break()
para("C. PROBAST+AI risk-of-bias and applicability assessment (Moons KGM, Damen JAA, "
     "Kaul T, et al. BMJ. 2025;388:e082505)",
     size=11, bold=True, space_before=8)
para("Judgment labels follow the PROBAST+AI tool: Low risk / High risk / Unclear for "
     "risk of bias; Low concerns / High concerns / Unclear for applicability.",
     size=9.5, italic=True)
PROBAST_HEADER = ["Domain", "Assessment aspect", "Risk of bias", "Applicability",
                  "Justification (abridged)"]
PROBAST_ROWS = [
    ["Participants", "Participant source, eligibility, and availability",
     "Low risk", "Low concerns",
     "Probability-based NHANES sample of non-institutionalized US men; eligibility "
     "(\u226520 years, valid MEC examination weight, recorded UI response) was "
     "prespecified and transparent. Men aged 20\u201339 were retained in development "
     "for precision only and are outside the intended use range."],
    ["Predictors", "Predictor definition, measurement, and application",
     "Low risk", "Low concerns",
     "A priori predictor set measured consistently across cycles by standardized "
     "NHANES interview and examination; no venipuncture or specialist test is "
     "required. Self-reported chronic conditions and race/ethnicity carry ordinary "
     "survey measurement error, acknowledged in the Discussion limitations."],
    ["Outcome", "Outcome definition and assessment",
     "High risk", "High concerns",
     "UI frequency and amount were self-reported in a standardized interview; the "
     "Sandvik ISI was validated against 48-hour pad weighing in women and has not "
     "been re-assessed against objective leakage in men. Assessor blinding is not "
     "applicable to self-report. The prespecified ISI \u22653 threshold, alternative "
     "ISI mappings, the severe ISI \u22658 outcome, and the label-flip simulation "
     "mitigate but do not remove this concern."],
    ["Analysis", "Sample size, missing data, model building, performance, and validation",
     "Low risk", "Low concerns",
     "pmsampsize event threshold met (events-per-variable 36.2 in derivation, 46.4 "
     "in validation); complete-case primary analysis with MICE (m = 20, Rubin pooled) "
     "sensitivity; LASSO confined to the derivation cohort; frozen equation evaluated "
     "in temporal validation and the pre-pandemic holdout; optimism bootstrapped; "
     "discrimination, calibration, DCA, NRI/IDI, and sensitivity analyses reported. "
     "Validation remains within the same NHANES survey frame (no independent external "
     "cohort), and local intercept recalibration is advised before deployment."],
]
make_table(PROBAST_HEADER, PROBAST_ROWS,
           [2.0, 3.2, 1.8, 1.8, 6.6], font_size=9)
para("Prepared by the authors against TRIPOD+AI (BMJ 2024;385:e078378), the "
     "STROBE statement (PLoS Med 2007;4(10):e297), and PROBAST+AI (BMJ "
     "2025;388:e082505). Manuscript section names correspond to the submitted "
     "manuscript.", size=9.5, italic=True, space_before=8)

# ---- Additional file 4: flow diagram
doc.add_page_break()
af_heading("Additional file 4")
pic = os.path.join(PROJ, "output", "figures", "Fig1_flow.png")
doc.add_picture(pic, width=Cm(13))
doc.paragraphs[-1].alignment = WD_ALIGN_PARAGRAPH.CENTER
para("Flow diagram of participant selection from NHANES 2007\u20132018 through "
     "complete-case derivation and validation cohorts; the supplementary pre-pandemic "
     "holdout (2017\u2013March 2020) is shown in the dashed box. Men aged 20\u201339 were "
     "included in model development but are outside the model\u2019s clinical deployment range.")

# ---- Additional file 5: age spline
doc.add_page_break()
af_heading("Additional file 5")
pic = os.path.join(PROJ, "output", "figures", "Fig5_age_RCS.png")
doc.add_picture(pic, width=Cm(13))
doc.paragraphs[-1].alignment = WD_ALIGN_PARAGRAPH.CENTER
para("Restricted cubic spline association between age and the odds ratio for "
     "moderate-to-severe UI in the derivation cohort (reference: age 40). P for "
     "nonlinearity = 0.294 (non-significant); the shaded band represents the "
     "95% confidence interval.")

# ---- Additional file 6: performance metrics
doc.add_page_break()
af_heading("Additional file 6")
para("Discrimination and calibration metrics by cohort.")
make_table(AF6_PERF_HEADER, AF6_PERF_ROWS, [5.6, 3.8, 4.4])

# ---- Additional file 7: model ladder
doc.add_page_break()
af_heading("Additional file 7")
para("Model ladder from age-only to full and parsimonious models.")
make_table(AF7_HEADER, AF7_ROWS, [2.6, 5.4, 2.6, 2.6, 4.2])

# ---- Additional file 8: NRI/IDI
af_heading("Additional file 8")
para("Net reclassification improvement (NRI) and integrated discrimination "
     "improvement (IDI) with bootstrap 95% confidence intervals "
     "(B = 500 resamples, validation cohort).")
make_table(AF8_HEADER, AF8_ROWS,
           [3.2, 2.1, 2.1, 2.2, 2.2, 2.3, 2.3])
para("Up/down denote the proportion of events or non-events moved up/down in "
     "predicted risk by the newer model. Confidence intervals are from 500 "
     "nonparametric bootstrap resamples.", size=9.5, italic=True)

# ---- Additional file 9: subgroup AUC
doc.add_page_break()
af_heading("Additional file 9")
para("Subgroup AUCs in the validation cohort.")
make_table(AF9_SUB_HEADER, AF9_SUB_ROWS, [2.8, 3.6, 1.8, 1.8, 1.8])

# ---- Additional file 10: DCA thresholds
doc.add_page_break()
af_heading("Additional file 10")
para("Decision-curve thresholds and numbers evaluated, missed, and avoided per "
     "1,000 men.")
make_table(AF10_DCA_HEADER, AF10_DCA_ROWS,
           [2.2, 1.6, 1.8, 1.9, 1.6, 2.0, 1.9, 2.0])

out_docx = os.path.join(SUB_SUP, "ESM_1_Supplementary_Information.docx")
doc.save(out_docx)
print("saved:", out_docx)
print("SI CSVs: AF1 regression OR, AF2 sensitivity, AF3 interactions, AF6 performance, AF7 ladder, AF8 NRI/IDI, AF9 subgroup AUC, AF10 DCA")
