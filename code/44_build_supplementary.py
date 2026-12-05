# -*- coding: utf-8 -*-
"""Build supplementary material for the IUN submission.

Outputs:
  1. SI source spreadsheets (CSV) for Online Resources 2, 3, 4, 5, mirrored to
     repo_package/output/tables and submission_IUN/07_supplementary.
  2. One combined Supplementary Information Word document (ESM_1) embedding the
     OR1 figure, OR2-OR5 tables, and the TRIPOD+AI / STROBE checklists.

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
SUB_SUP = os.path.join(PROJ, "submission_IUN", "07_supplementary")
os.makedirs(REPO_T, exist_ok=True)
os.makedirs(SUB_SUP, exist_ok=True)

# ------------------------------------------------------------------ data
OR2_HEADER = ["Model", "Variables", "AUC derivation", "AUC validation",
              "ΔAUC validation vs age-only"]
OR2_ROWS = [
    ["M0 age", "Age", "0.766", "0.782", "0.000"],
    ["M1 demo", "Age, race, PIR", "0.778", "0.788", "0.006"],
    ["M2 body", "Age, race, PIR, BMI", "0.785", "0.788", "0.006"],
    ["M3 full", "Age, race, PIR, BMI, hypertension, diabetes, stroke, depression",
     "0.806", "0.803", "0.021"],
    ["P1 simple", "Age, BMI, depression", "0.796", "0.797", "0.015"],
    ["P2 parsimonious", "Age, race, BMI, depression", "0.804", "0.799", "0.017"],
]

OR3_HEADER = ["Comparison", "IDI", "NRI", "Up events", "Down events",
              "Up non-events", "Down non-events"]
OR3_ROWS = [
    ["Full model vs age-only (M3 vs M0)", "0.030 (0.022–0.038)", "0.496 (0.414–0.575)",
     "0.498 (0.458–0.536)", "0.502 (0.464–0.542)", "0.250 (0.240–0.261)",
     "0.750 (0.739–0.760)"],
    ["Parsimonious P2 vs full (P2 vs M3)", "-0.002 (-0.004–-0.001)",
     "-0.127 (-0.210–-0.034)", "0.467 (0.426–0.511)", "0.533 (0.489–0.574)",
     "0.530 (0.515–0.544)", "0.470 (0.456–0.485)"],
]

OR4_HEADER = ["Analysis", "n", "Events", "AUC", "Key result"]
OR4_ROWS = [
    ["Complete-case main model", "6,759", "398", "0.806",
     "Age, NHB, BMI, depression significant"],
    ["MICE m = 20 (Rubin pooled)", "—", "—", "0.804 (0.803–0.806)",
     "OR directions consistent; stroke 1.58, P = 0.006"],
    ["Exclude DIQ code 3 (prediabetes)", "6,620", "384", "0.804",
     "Diabetes OR 1.048 (0.797–1.368), null unchanged"],
    ["Alternative ISI mapping", "6,759", "398", "0.806", "Key OR identical"],
    ["Outcome ISI ≥8", "6,759", "81", "0.840",
     "Age 1.073, NHB 1.903, depression 7.009; BMI null"],
    ["Validation recalibration", "6,388", "510", "0.803",
     "Brier 0.0666 → 0.0661; minimal improvement"],
    ["Subgroup interactions (BH FDR)", "—", "19 tests", "—",
     "No interaction FDR <0.05"],
    ["Simulation: 10% false-negative flip", "6,759", "360", "0.805 (0.797–0.810)",
     "Key ORs retained 97.5–100%; depression 4.121, NHB 1.690, age 1.066"],
    ["Simulation: 10% symmetric non-differential flip", "6,759", "994",
     "0.612 (0.594–0.628)",
     "Attenuation toward null; depression 1.744, NHB 1.163, age 1.019"],
]

OR5_HEADER = ["Modifier", "Interaction term", "P", "FDR (BH)"]
OR5_ROWS = [
    ["Age band", "Age × 40–59", "0.312", "0.985"],
    ["Age band", "Age × ≥60", "0.719", "0.985"],
    ["Age band", "Depression × 40–59", "0.559", "0.985"],
    ["Age band", "Depression × ≥60", "0.536", "0.985"],
    ["Race/ethnicity", "Age × Mexican American", "0.496", "0.985"],
    ["Race/ethnicity", "Age × Other Hispanic", "0.690", "0.985"],
    ["Race/ethnicity", "Age × Non-Hispanic Black", "0.816", "0.985"],
    ["Race/ethnicity", "Age × Other/Multiracial", "0.301", "0.985"],
    ["Race/ethnicity", "Depression × Mexican American", "0.385", "0.985"],
    ["Race/ethnicity", "Depression × Other Hispanic", "0.647", "0.985"],
    ["Race/ethnicity", "Depression × Non-Hispanic Black", "0.859", "0.985"],
    ["Race/ethnicity", "Depression × Other/Multiracial", "0.774", "0.985"],
    ["BMI category", "Age × BMI 25–29.9", "0.934", "0.985"],
    ["BMI category", "Age × BMI ≥30", "0.166", "0.985"],
    ["BMI category", "Depression × BMI 25–29.9", "0.903", "0.985"],
    ["BMI category", "Depression × BMI ≥30", "0.985", "0.985"],
    ["Diabetes", "Age × diabetes", "0.900", "0.985"],
    ["Diabetes", "Diabetes × depression", "0.501", "0.985"],
    ["Depression", "Age × depression", "0.781", "0.985"],
]

# ------------------------------------------------------------------ CSVs
def write_csv(name, header, rows):
    for folder in (REPO_T, SUB_SUP):
        with open(os.path.join(folder, name), "w", newline="",
                  encoding="utf-8-sig") as f:
            w = csv.writer(f)
            w.writerow(header)
            w.writerows(rows)

write_csv("OnlineResource2_model_ladder.csv", OR2_HEADER, OR2_ROWS)
write_csv("OnlineResource3_NRI_IDI.csv", OR3_HEADER, OR3_ROWS)
write_csv("OnlineResource4_sensitivity_analyses.csv", OR4_HEADER, OR4_ROWS)
write_csv("OnlineResource5_subgroup_interactions.csv", OR5_HEADER, OR5_ROWS)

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

def or_heading(text):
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

# ---- cover / identification block (Springer SI requirement)
para("Supplementary Information", size=14, bold=True,
     align=WD_ALIGN_PARAGRAPH.CENTER, space_after=8)
para("Development and Temporal Transportability Validation of a Clinical "
     "Prediction Model for Urinary Incontinence Severity in US Men Aged 40 Years "
     "and Older: NHANES 2007–2020", size=10.5,
     align=WD_ALIGN_PARAGRAPH.CENTER, space_after=3)
para("International Urology and Nephrology", size=10.5,
     align=WD_ALIGN_PARAGRAPH.CENTER, space_after=6)
para("Authors: Yaxiong Tang, Yun Tan, Cheng Ren", size=10.5,
     align=WD_ALIGN_PARAGRAPH.CENTER, space_after=3)
para("Corresponding author: Yaxiong Tang, Department of Urology, The First "
     "People’s Hospital of Neijiang, Neijiang, Sichuan 641000, China. "
     "Email: 22974530@qq.com", size=10.5,
     align=WD_ALIGN_PARAGRAPH.CENTER, space_after=6)
para("This file combines Online Resources 1–5 referenced in the manuscript. "
     "Online Resources 2, 3, 4, and 5 are also supplied as CSV source "
     "spreadsheets.", size=9.5, italic=True, space_after=6)

# ---- Online Resource 1
or_heading("Online Resource 1")
para("Restricted cubic spline association between age and the predicted "
     "probability of moderate-to-severe UI in the derivation cohort. P for "
     "nonlinearity = 0.294 (non-significant); the shaded band represents the "
     "95% confidence interval.")
pic = os.path.join(PROJ, "output", "figures", "Fig5_age_RCS.png")
doc.add_picture(pic, width=Cm(13))
doc.paragraphs[-1].alignment = WD_ALIGN_PARAGRAPH.CENTER

# ---- Online Resource 2
doc.add_page_break()
or_heading("Online Resource 2")
para("Model ladder from age-only to full and parsimonious models.")
make_table(OR2_HEADER, OR2_ROWS,
           [2.6, 5.4, 2.6, 2.6, 4.2])

# ---- Online Resource 3
or_heading("Online Resource 3")
para("Net reclassification improvement (NRI) and integrated discrimination "
     "improvement (IDI) with bootstrap 95% confidence intervals "
     "(B = 500 resamples, validation cohort).")
make_table(OR3_HEADER, OR3_ROWS,
           [3.2, 2.1, 2.1, 2.2, 2.2, 2.3, 2.3])
para("Up/down denote the proportion of events or non-events moved up/down in "
     "predicted risk by the newer model. Confidence intervals are from 500 "
     "nonparametric bootstrap resamples.", size=9.5, italic=True)

# ---- Online Resource 4
doc.add_page_break()
or_heading("Online Resource 4")
para("Sensitivity analyses and outcome-misclassification simulation.")
make_table(OR4_HEADER, OR4_ROWS,
           [3.6, 1.7, 1.5, 2.6, 8.0])

# ---- Online Resource 5
doc.add_page_break()
or_heading("Online Resource 5")
para("Subgroup interaction tests (Wald interaction terms, Benjamini–Hochberg "
     "FDR) and completed TRIPOD+AI and STROBE checklists.")
make_table(OR5_HEADER, OR5_ROWS,
           [2.8, 8.6, 3.0, 3.0])
para("No interaction term reached FDR <0.05.", size=9.5, italic=True)

# ---- TRIPOD+AI checklist
para("A. TRIPOD+AI statement (Collins GS, et al. BMJ. 2024;385:e078378)",
     size=11, bold=True, space_before=8)
TRIPOD = [
    ["1", "Title", "Identify the study as developing/evaluating a multivariable prediction model, target population, and outcome",
     "Title page; Abstract", "Reported"],
    ["2", "Abstract", "Structured abstract covering objective, methods, results, conclusion",
     "Abstract (Purpose, Methods, Results, Conclusion)", "Reported"],
    ["3a", "Background", "Healthcare context (diagnostic/prognostic), rationale, references to existing models",
     "Introduction", "Reported"],
    ["3b", "Target population and purpose", "Target population, intended purpose in care pathway, intended users",
     "Introduction; Methods – Study population; Discussion – deployment", "Reported"],
    ["3c", "Sociodemographic inequalities", "Known health inequalities between sociodemographic groups",
     "Introduction (racial disparities); Discussion (race/ethnicity)", "Reported"],
    ["4", "Objectives", "Specify objectives, including development and/or validation",
     "Abstract; Methods; Conclusion", "Reported"],
    ["5a", "Data sources", "Separate sources for development and evaluation datasets, rationale, representativeness",
     "Methods – Study design and data source; Study population", "Reported"],
    ["5b", "Dates of data collection", "Start/end of participant accrual; follow-up end date",
     "Methods – Study design (2007–2018; holdout 2017–March 2020)", "Reported"],
    ["6a", "Setting", "Study setting (primary/secondary care, general population), centres",
     "Methods – Study population (community-dwelling US men)", "Reported"],
    ["6b", "Eligibility criteria", "Eligibility criteria for participants",
     "Methods – Study population; Fig. 1 flow diagram", "Reported"],
    ["6c", "Treatments received", "Treatments received and how handled",
     "NA: survey dataset contains no treatment variable", "NA"],
    ["7", "Data preparation", "Pre-processing and quality checking, consistency across groups",
     "Methods – Predictors; Statistical analysis", "Reported"],
    ["8a", "Outcome definition", "Outcome and time horizon, how/when assessed, rationale",
     "Methods – Outcome definition", "Reported"],
    ["8b", "Outcome assessors", "Qualifications/demographics of subjective outcome assessors",
     "NA: outcome is self-reported via standardized NHANES questionnaire; assessor qualifications not applicable", "NA"],
    ["8c", "Outcome blinding", "Actions to blind outcome assessment",
     "NA: self-reported survey; no assessor blinding process", "NA"],
    ["9a", "Initial predictors", "Choice of initial predictors and any pre-selection",
     "Methods – Predictors; Model development (LASSO selection)", "Reported"],
    ["9b", "Predictor definition", "Define all predictors, how/when measured, blinding",
     "Methods – Predictors", "Reported"],
    ["9c", "Predictor assessors", "Qualifications/demographics of predictor assessors",
     "NA: predictors from standardized NHANES examination/questionnaire", "NA"],
    ["10", "Sample size", "How study size was arrived at; sufficiency; sample size calculation",
     "Methods – Sample size; pmsampsize events and EPV reported", "Reported"],
    ["11", "Missing data", "How missing data were handled; reasons for omitting data",
     "Methods – Missing data; MICE m = 20 (Rubin pooled)", "Reported"],
    ["12a", "Data partition", "How data were used for development/evaluation; partitioning",
     "Methods – Study design; Temporal validation and holdout evaluation", "Reported"],
    ["12b", "Predictor handling", "Functional form, rescaling, transformation, standardization",
     "Methods – Statistical analysis; restricted cubic spline for age; predictor scaling", "Reported"],
    ["12c", "Model building", "Model type, rationale, building steps, tuning, internal validation",
     "Methods – Model development; bootstrap optimism correction", "Reported"],
    ["12d", "Heterogeneity across clusters", "Handling/quantifying parameter and performance heterogeneity across clusters",
     "Single NHANES frame; subgroup and holdout evaluation reported; no cluster structure", "Reported (limited)"],
    ["12e", "Performance measures", "Measures/plots for discrimination, calibration, clinical utility; model comparison",
     "Methods – Statistical analysis; Results; Fig. 3, Fig. 4; Tables 3–5", "Reported"],
    ["12f", "Model updating", "Any recalibration arising from evaluation, overall or by group",
     "Results – Sensitivity analyses; Discussion (local intercept recalibration before deployment)", "Reported"],
    ["12g", "Prediction calculation", "How predictions were calculated (formula, code, object)",
     "Frozen equation in Results; nomogram Fig. 2; archived analysis code", "Reported"],
    ["13", "Class imbalance", "Class imbalance methods and subsequent recalibration",
     "NA: no resampling/weighting for imbalance; outcome prevalence and events reported", "NA"],
    ["14", "Fairness", "Approaches to address model fairness and rationale",
     "Subgroup performance Table 4; interaction tests Online Resource 5; Discussion race/ethnicity", "Reported"],
    ["15", "Model output", "Model output (probability/classification); thresholds and rationale",
     "Predicted probability output; DCA thresholds Fig. 4 and Table 5", "Reported"],
    ["16", "Development vs evaluation data", "Differences in setting, eligibility, outcome, predictors",
     "Methods; Results – Participants; Discussion limitations", "Reported"],
    ["17", "Ethical approval", "IRB/ethics committee; informed consent or waiver",
     "Statements – Ethics approval and consent to participate", "Reported"],
    ["18a", "Funding", "Funding source and role of funders",
     "Statements – Funding", "Reported"],
    ["18b", "Conflicts of interest", "Conflicts and financial disclosures for all authors",
     "Statements – Competing interests", "Reported"],
    ["18c", "Protocol", "Where protocol can be accessed, or state none prepared",
     "No separate protocol prepared; analysis code archived", "Reported"],
    ["18d", "Registration", "Study registration name/number, or state not registered",
     "Secondary analysis of public NHANES data; not registered", "Reported"],
    ["18e", "Data sharing", "Availability of study data",
     "Data availability (NCHS NHANES public download)", "Reported"],
    ["18f", "Code sharing", "Availability of analytical code",
     "Data availability; code and variable dictionary archived in public repository", "Reported"],
    ["19", "Patient and public involvement", "Patient/public involvement in design, conduct, reporting, or state none",
     "No patient or public involvement", "Reported"],
    ["20a", "Participant flow", "Flow through study; numbers with/without outcome; follow-up",
     "Results – Participants; Fig. 1 flow diagram", "Reported"],
    ["20b", "Baseline characteristics", "Characteristics by source/setting; dates, predictors, treatments, events, missing data",
     "Table 1; Results – Participants", "Reported"],
    ["20c", "Evaluation vs development distribution", "Comparison of predictor/outcome distribution between evaluation and development",
     "Table 1; subgroup Table 4", "Reported"],
    ["21", "Participants and events per analysis", "Participants and outcome events in each analysis",
     "Results; Tables 1–3; pre-pandemic holdout", "Reported"],
    ["22", "Model specification", "Full model details (formula/code) allowing prediction in new individuals",
     "Frozen equation in Results; archived code and model object", "Reported"],
    ["23a", "Performance estimates", "Performance estimates with CIs, including key subgroups",
     "Table 3; Table 4; Fig. 3", "Reported"],
    ["23b", "Cluster heterogeneity", "Heterogeneity in performance across clusters",
     "NA: single survey frame; subgroup interaction results in Online Resource 5", "NA"],
    ["24", "Model updating", "Results of any updating, updated model and subsequent performance",
     "Recalibration sensitivity analysis; Discussion", "Reported"],
    ["25", "Interpretation", "Overall interpretation, fairness in context of objectives and prior studies",
     "Discussion", "Reported"],
    ["26", "Limitations", "Limitations, effects on bias, uncertainty, generalizability",
     "Discussion – limitations paragraph", "Reported"],
    ["27a", "Handling poor inputs", "How poor-quality or unavailable predictor values should be handled",
     "Discussion – deployment; missing data methods", "Reported"],
    ["27b", "User interaction and expertise", "Required user interaction and level of expertise",
     "Discussion – parsimonious P2 deployment; PHQ-9 in waiting room", "Reported"],
    ["27c", "Next steps", "Future research for applicability and generalizability",
     "Discussion – next steps; prospective external validation", "Reported"],
]
make_table(["Item", "Section/topic", "Checklist item (abridged)", "Reporting location", "Status"],
           TRIPOD, [1.4, 2.8, 5.2, 5.4, 2.6], font_size=9)

# ---- STROBE checklist
doc.add_page_break()
para("B. STROBE statement (von Elm E, et al. PLoS Med. 2007;4(10):e297)",
     size=11, bold=True, space_before=8)
STROBE = [
    ["1", "Title and abstract", "Title/abstract indicate observational study design", "Title page; Abstract", "Reported"],
    ["2", "Background/rationale", "Scientific background and rationale", "Introduction", "Reported"],
    ["3", "Objectives", "Objectives, including hypotheses", "Abstract; Methods; Conclusion", "Reported"],
    ["4", "Study design", "Key elements of study design", "Methods – Study design and data source", "Reported"],
    ["5", "Setting", "Study setting (location, periods)", "Methods – Study population; data cycles", "Reported"],
    ["6", "Participants", "Cohort/eligibility, recruitment and follow-up", "Methods – Study population; Fig. 1", "Reported"],
    ["7", "Variables", "Outcome, predictors, confounders, effect modifiers", "Methods – Outcome definition; Predictors", "Reported"],
    ["8", "Data sources/measurement", "Data sources and measurement definitions", "Methods – Predictors; Study design", "Reported"],
    ["9", "Bias", "Potential sources of bias and steps to address", "Methods – Sensitivity analyses; Discussion", "Reported"],
    ["10", "Study size", "How study size was determined", "Methods – Sample size", "Reported"],
    ["11", "Quantitative variables", "Handling of quantitative variables in analysis", "Methods – Statistical analysis; RCS age", "Reported"],
    ["12", "Statistical methods", "Statistical methods, subgroup and sensitivity analyses", "Methods – Statistical analysis; Sensitivity analyses", "Reported"],
    ["13", "Participants", "Numbers at each stage; loss of participants", "Results – Participants; Fig. 1", "Reported"],
    ["14", "Descriptive data", "Baseline characteristics and missing data", "Table 1; Results – Participants", "Reported"],
    ["15", "Outcome data", "Number of outcome events per cohort", "Results – Participants; Tables 1–3", "Reported"],
    ["16", "Main results", "Unadjusted/adjusted estimates with CIs", "Table 2; Table 3", "Reported"],
    ["17", "Other analyses", "Subgroup, interaction and other analyses performed", "Table 4; Online Resource 4; Online Resource 5", "Reported"],
    ["18", "Key results", "Summary of key results with reference to study objectives", "Discussion; Conclusion", "Reported"],
    ["19", "Limitations", "Limitations, sources of potential bias or imprecision", "Discussion – limitations", "Reported"],
    ["20", "Generalizability", "External validity/generalizability of results", "Discussion – validation hierarchy; limitations", "Reported"],
    ["21", "Interpretation", "Interpretation consistent with data, balancing risks", "Discussion", "Reported"],
    ["22", "Funding", "Source of funding and role of funders", "Statements – Funding", "Reported"],
]
make_table(["Item", "Topic", "Checklist item", "Reporting location", "Status"],
           STROBE, [1.4, 2.8, 5.0, 5.6, 2.6], font_size=9)
para("Prepared by the authors against TRIPOD+AI (BMJ 2024;385:e078378) and the "
     "STROBE statement (PLoS Med 2007;4(10):e297). Manuscript section names "
     "correspond to the submitted manuscript.", size=9.5, italic=True, space_before=8)

out_docx = os.path.join(SUB_SUP, "ESM_1_Supplementary_Information.docx")
doc.save(out_docx)
print("saved:", out_docx)
print("SI CSVs: OR2 ladder, OR3 NRI/IDI, OR4 sensitivity, OR5 interactions")
