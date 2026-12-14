# -*- coding: utf-8 -*-
"""Build the BMC Public Health main manuscript.

Rebuilt for a public-health venue from the frozen baseline model:
  - section headings: Background / Methods / Results / Discussion / Conclusions
  - Vancouver numbered bracketed citations (plain, not superscript)
  - double line spacing, line and page numbering, no internal page breaks
  - consolidated Declarations block (ethics, consent, data availability,
    competing interests, funding, authors' contributions, acknowledgements)
  - Additional file 1–10 relabeling in order of first citation

All closed-loop numbers are frozen; do not edit values without re-derivation.
"""
import os
import re
from docx import Document
from docx.shared import Pt, Cm, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.oxml.ns import qn
from docx.oxml import OxmlElement

PROJ = r"C:\Users\Administrator\Doubao\chats\2026-12-05\new-chat"
OUT_MAIN = os.path.join(PROJ, "submission_BMC", "01_manuscript", "BMC_manuscript.docx")

TITLE = ("A Zero-Cost Risk-Stratification Tool for Community-Based Screening of "
         "Moderate-to-Severe Urinary Incontinence in US Men Aged 40 Years and Older: "
         "Development and Temporal Validation Using Nationally Representative Data")


# --------------------------------------------------------------------- helpers
def new_doc():
    doc = Document()
    sec = doc.sections[0]
    sec.top_margin = Cm(2.5); sec.bottom_margin = Cm(2.5)
    sec.left_margin = Cm(2.5); sec.right_margin = Cm(2.5)
    normal = doc.styles["Normal"]
    normal.font.name = "Times New Roman"
    normal.font.size = Pt(12)
    normal.element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
    normal.paragraph_format.space_after = Pt(6)
    normal.paragraph_format.line_spacing = 2.0
    # continuous line numbering
    ln = OxmlElement("w:lnNumType")
    ln.set(qn("w:countBy"), "1"); ln.set(qn("w:start"), "1")
    ln.set(qn("w:restart"), "continuous")
    sec._sectPr.append(ln)
    # footer page number
    fp = sec.footer.paragraphs[0]
    fp.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = fp.add_run()
    f1 = OxmlElement("w:fldChar"); f1.set(qn("w:fldCharType"), "begin")
    it = OxmlElement("w:instrText"); it.set(qn("xml:space"), "preserve"); it.text = "PAGE"
    f2 = OxmlElement("w:fldChar"); f2.set(qn("w:fldCharType"), "end")
    run._r.append(f1); run._r.append(it); run._r.append(f2)
    return doc


def _set_run(run, size=12, bold=False, italic=False, color=(0, 0, 0)):
    run.font.name = "Times New Roman"
    run._element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
    run.font.size = Pt(size)
    run.font.bold = bold
    run.font.italic = italic
    run.font.color.rgb = RGBColor(*color)


_CITE = re.compile(r"\[(\d+(?:[,\u2013\-]\d+)*)\]")


def para(doc, text="", size=12, bold=False, italic=False, align=None,
         space_after=6, space_before=0, indent=0, cite=False):
    p = doc.add_paragraph()
    if align is not None:
        p.alignment = align
    p.paragraph_format.space_after = Pt(space_after)
    p.paragraph_format.space_before = Pt(space_before)
    if indent:
        p.paragraph_format.first_line_indent = Cm(indent)
    if not text:
        return p
    if cite:
        pos = 0
        for m in _CITE.finditer(text):
            if m.start() > pos:
                r = p.add_run(text[pos:m.start()]); _set_run(r, size=size, bold=bold, italic=italic)
            r = p.add_run("[" + m.group(1) + "]"); _set_run(r, size=size, bold=bold, italic=italic)
            pos = m.end()
        if pos < len(text):
            r = p.add_run(text[pos:]); _set_run(r, size=size, bold=bold, italic=italic)
    else:
        r = p.add_run(text); _set_run(r, size=size, bold=bold, italic=italic)
    return p


def heading(doc, text, level=1):
    sizes = {1: 14, 2: 12, 3: 12}
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(12 if level == 1 else 8)
    p.paragraph_format.space_after = Pt(6)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(text); _set_run(r, size=sizes[level], bold=True)
    return p


def add_ref(doc, text):
    p = doc.add_paragraph()
    p.paragraph_format.left_indent = Cm(0.75)
    p.paragraph_format.first_line_indent = Cm(-0.75)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.line_spacing = 2.0
    r = p.add_run(text); _set_run(r, size=10.5)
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


def make_table(doc, headers, rows, widths=None, font_size=10.5):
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
        p = hdr[j].paragraphs[0]; p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        r = p.add_run(h); _set_run(r, size=font_size, bold=True)
        _set_cell_border(hdr[j], top=12, bottom=6)
    for ri, row in enumerate(rows):
        cells = t.add_row().cells
        for j, val in enumerate(row):
            cells[j].text = ""
            p = cells[j].paragraphs[0]
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER if j > 0 else WD_ALIGN_PARAGRAPH.LEFT
            r = p.add_run(str(val)); _set_run(r, size=font_size)
        if ri == len(rows) - 1:
            for cell in cells:
                _set_cell_border(cell, bottom=12)
    if widths:
        for j, w in enumerate(widths):
            for row in t.rows:
                row.cells[j].width = Cm(w)
    doc.add_paragraph().paragraph_format.space_after = Pt(2)
    return t


# ================================================================ MAIN DOCUMENT
doc = new_doc()

# ---------------- Title block
para(doc, TITLE, size=16, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER,
     space_before=12, space_after=12)

def author_line(parts, size=10.5, space_after=2, center=True):
    p = doc.add_paragraph()
    if center:
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(space_after)
    for text, sup in parts:
        r = p.add_run(text); _set_run(r, size=size)
        r.font.superscript = bool(sup)
    return p

author_line([("Yaxiong Tang", 0), ("1", 1), (" MMed, Yun Tan", 0), ("2", 1),
             (" BMed, Cheng Ren", 0), ("3", 1), (" MMed", 0)], space_after=4)
author_line([("1", 1), (" Department of Urology, The First People\u2019s Hospital of Neijiang, "
             "Neijiang, Sichuan 641000, China. ORCID: 0009-0000-4374-9642", 0)])
author_line([("2", 1), (" Health Management Center, The First People\u2019s Hospital of Neijiang, "
             "Neijiang, Sichuan 641000, China. ORCID: 0009-0007-9680-7843", 0)])
author_line([("3", 1), (" Department of Urology, The First People\u2019s Hospital of Neijiang, "
             "Neijiang, Sichuan 641000, China. ORCID: 0009-0008-2479-2432", 0)],
             space_after=4)
para(doc, "Corresponding author: Yaxiong Tang, Department of Urology, The First People\u2019s "
     "Hospital of Neijiang, Neijiang, Sichuan 641000, China. Email: "
     "22974530@qq.com; ORCID: 0009-0000-4374-9642",
     size=10.5, align=WD_ALIGN_PARAGRAPH.CENTER, space_after=10)

# ---------------- Abstract
heading(doc, "Abstract", 1)
para(doc, "Background", bold=True, space_after=2)
para(doc, "Moderate-to-severe urinary incontinence (UI) is an under-recognized public-health "
     "burden among ageing men, yet nationally representative prevalence estimates and "
     "deployable risk-stratification tools for men are scarce. We estimated the burden of "
     "moderate-to-severe UI among US men aged 40 years and older and developed a "
     "population-based risk-stratification model from repeated National Health and Nutrition "
     "Examination Survey (NHANES) cycles.", indent=0)

para(doc, "Methods", bold=True, space_after=2)
para(doc, "NHANES 2007\u20132018 were split into a derivation cohort (2007\u20132012) and a "
     "frozen-equation temporal validation cohort (2013\u20132018); a 2017\u2013March 2020 "
     "pre-pandemic sample served as a supplementary holdout. The outcome was "
     "moderate-to-severe UI (Sandvik Incontinence Severity Index, ISI \u22653). Predictors were "
     "screened by least absolute shrinkage and selection operator (LASSO) in the derivation "
     "cohort and refit by multivariable logistic regression; discrimination, calibration, "
     "decision-curve net benefit, and reclassification (net reclassification improvement, "
     "NRI; integrated discrimination improvement, IDI) were summarized with bootstrap 95% "
     "confidence intervals.", indent=0)

para(doc, "Results", bold=True, space_after=2)
para(doc, "Complete cases numbered 6,759 derivation men (398 events) and 6,388 validation "
     "men (510 events). Validation AUC was 0.803 (95% CI 0.784\u20130.823), calibration "
     "slope 0.963 (0.872\u20131.054), and Brier score 0.0666. A parsimonious version requiring "
     "only age, race/ethnicity, body mass index (BMI), and PHQ-9-defined depression achieved "
     "a validation AUC of 0.799, within 0.004 of the full model. In the pre-pandemic holdout "
     "(3,280 men, 328 events), AUC was 0.790 (0.764\u20130.816) and slope 0.959 "
     "(0.839\u20131.078).", indent=0)

para(doc, "Conclusions", bold=True, space_after=2)
para(doc, "A zero-cost, questionnaire- and anthropometry-based risk-stratification aid "
     "identifies community-dwelling men aged \u226540 who may warrant further continence "
     "assessment. Performance was preserved across later survey cycles, supporting "
     "primary-care and community screening pending replication in an independent "
     "prospective cohort.", indent=0)

para(doc, "Keywords", bold=True, space_after=2)
para(doc, "urinary incontinence; men; risk stratification; nomogram; NHANES; decision curve "
     "analysis; chronic disease epidemiology", indent=0)

# ---------------- Background
heading(doc, "Background", 1)

para(doc, "Male urinary incontinence (UI) remains predominantly framed in urological practice "
     "as a post-prostatectomy complication\u2014after radical prostatectomy or outlet surgery. "
     "Yet nationally representative data show that most affected community-dwelling men have "
     "never undergone prostate surgery, and their symptom severity is rarely stratified in "
     "routine care. Population surveys report a substantial, age-related burden of UI among "
     "US men,[1,2] comparable in quality-of-life impact to female UI, arising from a mixture "
     "of outlet dysfunction, detrusor overactivity, sphincteric impairment, and comorbidity.",
     cite=True)

para(doc, "Existing male-specific evidence has mostly come from cross-sectional association "
     "studies. Obesity and abdominal adiposity have been linked to male UI in NHANES "
     "samples,[3] and depressive symptoms to UI and its severity in men.[4] Recent NHANES "
     "analyses in women examined visceral fat in relation to UI severity and early risk "
     "stratification,[5] and LASSO-to-nomogram prediction tools have been developed for "
     "chronic disease risk using nationally representative NHANES data.[6] These studies "
     "identify correlates or single-condition models but do not produce a multivariable "
     "equation that ranks individual men by UI severity.", cite=True)

para(doc, "The International Continence Society (ICS) standardized lower urinary tract "
     "terminology and severity grading,[7] whereas AUA/SUFU guidance addresses "
     "incontinence after prostate treatment[8] and adult neurogenic lower urinary tract "
     "dysfunction;[9] neither framework endorses an instrument that triages "
     "community-dwelling men by severity before urodynamic referral.", cite=True)

para(doc, "Clinical prediction models translate multiple correlates into a single risk "
     "estimate and can support triage where immediate urodynamic testing is unavailable. "
     "Most published UI nomograms, however, derive from post-surgical or female-only cohorts "
     "and target postoperative continence rather than prevalent community symptom severity. "
     "From a public-health screening perspective, what is lacking is not another association "
     "study identifying risk factors for male UI, but a tool that a community health worker "
     "or primary-care clinician can apply without laboratory testing or urodynamic referral. "
     "Male UI is an underserved screening population: symptoms are often attributed to a "
     "prostate or outlet operation, yet most affected community-dwelling men have never "
     "undergone urological intervention, and\u2014in contrast to the established female UI "
     "care continuum\u2014no community screening pathway for men is in place. A low-cost "
     "instrument administered without urological infrastructure could reach this "
     "underserved group. Such a tool would need to be zero-cost, calculable from routinely "
     "available information, and stable across time periods to remain transportable as "
     "population characteristics shift.")

para(doc, "We therefore developed a prediction model for moderate-to-severe UI in "
     "community-dwelling men using NHANES 2007\u20132012 as the derivation sample, froze the "
     "equation without retraining, and evaluated it in NHANES 2013\u20132018, with a "
     "pre-pandemic 2017\u2013March 2020 sample as a supplementary extension holdout. The target "
     "deployment population was men aged 40 years and older; men aged 20\u201339 were retained "
     "in development to preserve sample size but are outside the model\u2019s clinical range.")

# ---------------- Methods
heading(doc, "Methods", 1)

heading(doc, "Study design and data source", 2)
para(doc, "This retrospective, repeated cross-sectional prediction-model study followed "
     "the TRIPOD+AI reporting guideline for clinical prediction models[10] and the STROBE "
     "statement for observational studies.[11] It was designed as the development and "
     "temporal validation of a community-based screening tool, not as an aetiological "
     "analysis of UI risk factors. Data were drawn from the National Health and Nutrition "
     "Examination Survey (NHANES), an ongoing stratified multistage probability survey of "
     "the non-institutionalized US population administered by the National Center for "
     "Health Statistics.[12] Six cycles were pooled: 2007\u20132008, 2009\u20132010, and "
     "2011\u20132012 (derivation) and 2013\u20132014, 2015\u20132016, and 2017\u20132018 "
     "(validation). The pre-pandemic pooled 2017\u2013March 2020 file was analyzed separately "
     "as a holdout and was not used for model fitting or variable selection.", cite=True)

heading(doc, "Study population", 2)
para(doc, "Eligible participants were men aged 20 years or older, examined at the Mobile "
     "Examination Center (MEC) with a valid MEC weight and a recorded UI response. Women, "
     "men younger than 20, those without a weight, and those missing the outcome were "
     "excluded. Derivation and validation were split by survey cycle rather than random "
     "allocation, so the validation cohort represented a later, separate temporal sample. "
     "The intended clinical deployment population was men aged 40 years or older; "
     "participants aged 20\u201339 were retained in the development sample to preserve "
     "precision but are outside the model\u2019s intended use range.")

heading(doc, "Outcome definition", 2)
para(doc, "The primary outcome was moderate-to-severe UI based on the Sandvik Incontinence "
     "Severity Index (ISI), validated for epidemiological surveys.[13] UI frequency "
     "(KIQ005) and leakage amount (KIQ010) were recorded in the MEC interview; refused, "
     "don\u2019t-know, or missing responses were treated as missing. The ISI was computed as "
     "the product of a four-level frequency score and a three-level leakage-amount score "
     "(possible values 1, 2, 3, 4, 6, 8, 9, 12). The primary outcome was ISI \u22653, "
     "following the threshold used in prior NHANES-based male UI analyses;[3] bands 1\u20132, "
     "3\u20136, and 8\u201312 denote mild, moderate, and severe leakage. Prespecified secondary "
     "outcomes were ISI \u22658 (severe UI) and a four-level ordered category.", cite=True)

heading(doc, "Predictors", 2)
para(doc, "Candidate predictors were selected a priori from variables available "
     "consistently across cycles: age (continuous); race/ethnicity (Mexican American, "
     "Other Hispanic, Non-Hispanic White reference, Non-Hispanic Black, Other/Multiracial); "
     "poverty-to-income ratio (PIR, capped at 5); BMI; self-reported hypertension, "
     "diabetes, and stroke; and depression. Depression was defined by PHQ-9 score \u226510 "
     "(DPQ010\u2013DPQ090; any missing item rendered the score missing).[14] Diabetes code 3 "
     "(borderline/prediabetes) was grouped with non-diabetes in the main analysis and "
     "examined in a sensitivity analysis.", cite=True)

heading(doc, "Sample size", 2)
para(doc, "Sample size was assessed with the pmsampsize approach for binary prediction "
     "models.[15] The final model had eight predictors and 11 degrees of freedom (four "
     "non-White race/ethnicity dummies, Non-Hispanic White reference). With an anticipated "
     "C-statistic of 0.72 and derivation weighted prevalence 4.46%, 156.4 events and "
     "3,506 participants were required. The derivation complete-case sample contributed "
     "398 events (events-per-variable 36.2) and the validation sample 510 events (46.4), "
     "both above threshold.", cite=True)

heading(doc, "Model development", 2)
para(doc, "Variable selection was performed only in the derivation cohort. LASSO logistic "
     "regression with 10-fold cross-validation (alpha = 1) screened candidates;[16] "
     "retained variables were refit in ordinary multivariable logistic regression as the "
     "primary reportable model. Age was retained by design. Restricted cubic splines "
     "(four knots) tested nonlinearity of age, BMI, and PIR; the age spline "
     "(\u03c7\u00b2 = 2.45, df = 2, P = 0.294) and BMI spline (P = 0.365) were non-significant, so "
     "these terms entered linearly; variance inflation factors were all below 1.32. We "
     "deliberately restricted the final model to logistic regression rather than tree-based "
     "or neural-network approaches, to preserve coefficient-level interpretability, enable "
     "nomogram deployment without software, and meet the point-of-care calculability "
     "requirement.", cite=True)

heading(doc, "Temporal validation and holdout evaluation", 2)
para(doc, "The derivation intercept and coefficients were frozen before evaluation; no "
     "variable reselection, coefficient retraining, or recalibration was performed in "
     "validation. The frozen linear predictor was converted to probabilities by the "
     "logistic function and evaluated unchanged in the 2017\u2013March 2020 holdout. A "
     "recalibration sensitivity analysis (intercept and slope) was reported separately.")

heading(doc, "Missing data", 2)
para(doc, "The primary analysis used complete cases. Missing predictors were also "
     "imputed by MICE (20 imputations; logistic regression for categorical, predictive "
     "mean matching for continuous variables);[17] the UI outcome was not imputed, and "
     "imputed models were pooled by Rubin\u2019s rules. Complete-case and MICE-pooled results "
     "were concordant (Additional file 1).", cite=True)

heading(doc, "Statistical analysis and performance measures", 2)
para(doc, "Survey-weighted prevalence and baseline descriptives used the MEC examination "
     "weight WTMEC2YR divided by cycles per cohort (three); the holdout used the pooled "
     "WTMECPRP weight without division, following the NHANES analytic guidelines for "
     "complex survey estimation. Variance was estimated by Taylor series linearization "
     "using the primary sampling unit SDMVPSU and stratum SDMVSTRA. The prediction model was "
     "fitted on unweighted complete cases; survey weights were not incorporated into the "
     "logistic equation, and the MICE-pooled sensitivity models were likewise unweighted. "
     "Continuous variables are mean (SD) or median (IQR); categorical variables are "
     "weighted column percentages; cohorts were compared by design-adjusted Wald and "
     "chi-square tests.")

para(doc, "Discrimination was summarized by AUC with 95% CIs from 1,000 bootstrap "
     "resamples; internal optimism was bootstrapped in derivation. Calibration encompassed "
     "slope, intercept, Brier score, Brier skill score, expected/observed ratio, Emax, "
     "and ICI;[18] the Hosmer\u2013Lemeshow test was reported as a large-sample-sensitive "
     "supplement. Clinical utility was assessed by decision-curve analysis reporting net "
     "benefit and numbers evaluated, missed, and avoided per 1,000 men at 6%, 10%, 15%, "
     "and 20% thresholds.[19] Added value beyond age alone was quantified by NRI and IDI "
     "with bootstrap 95% CIs.[20] Prespecified subgroups were age band, race/ethnicity, "
     "diabetes, hypertension, and depression; interactions were Benjamini\u2013Hochberg "
     "adjusted.", cite=True)

heading(doc, "Sensitivity analyses", 2)
para(doc, "Robustness was examined by complete-case versus MICE models, exclusion of "
     "borderline/prediabetes participants, an alternative ISI mapping, the severe ISI "
     "\u22658 outcome, validation recalibration, and subgroup interactions; a restricted "
     "\u226540-year derivation model checked coefficient stability. Because self-reported UI "
     "is subject to under-reporting in community surveys, a 100-replicate simulation "
     "flipped 10% of outcome labels under false-negative-only and symmetric "
     "non-differential scenarios to test whether screening performance remained adequate "
     "under realistic reporting conditions. Results are in Additional files 2 and 3. "
     "Risk of bias and applicability were assessed with PROBAST+AI, and the four-domain "
     "judgment is summarized in Additional file 3.[21]", cite=True)

heading(doc, "Software and reporting", 2)
para(doc, "Analyses were performed in R 4.6.2 (survey, pROC, rms, glmnet, mice, "
     "tableone, haven). The model followed TRIPOD+AI and STROBE checklists; two-sided "
     "P < 0.05 was considered significant, and all ORs are presented with 95% CIs.")

# ---------------- Results
heading(doc, "Results", 1)

heading(doc, "Participants", 2)
para(doc, "From 59,842 NHANES 2007\u20132018 participants, women, men younger than 20, those "
     "without an examination weight, and those missing predictors or outcome were excluded "
     "(Additional file 4), leaving 13,147 complete cases: 6,759 derivation and 6,388 validation men. "
     "The unrestricted derivation sample had 467 events (weighted prevalence 4.46%, 95% CI "
     "3.86\u20135.06%; 398 complete-case events, 5.89%); the unrestricted validation sample had "
     "610 events among 7,834 men (weighted 6.32%, 95% CI 5.56\u20137.09%; 510 complete-case "
     "events, 7.98%). Baseline characteristics are shown in Table 1; the validation cohort "
     "was older, with higher BMI and higher hypertension and diabetes proportions.")

para(doc, "Table 1. Baseline characteristics of the derivation and validation cohorts",
     bold=True, space_after=2)
make_table(doc,
    ["Characteristic", "Derivation 2007\u20132012", "Validation 2013\u20132018", "P"],
    [
        ["n (unweighted; events)", "8,346 (467)", "7,834 (610)", "\u2014"],
        ["Age, years, mean (SD)", "46.3 (16.5)", "47.2 (17.0)", "0.054"],
        ["PIR, median (IQR)", "3.1 (1.5\u20135.0)", "3.1 (1.6\u20135.0)", "0.648"],
        ["BMI, kg/m\u00b2, median (IQR)", "27.8 (24.6\u201331.5)", "28.3 (25.0\u201332.5)", "<0.001"],
        ["Nocturia, times/night, median (IQR)", "1.0 (0.0\u20131.0)", "1.0 (0.0\u20132.0)", "0.001"],
        ["Race/ethnicity: Mexican American", "9.0%", "9.5%", "0.254"],
        ["Race/ethnicity: Other Hispanic", "5.5%", "6.2%", ""],
        ["Race/ethnicity: Non-Hispanic White", "68.1%", "64.1%", ""],
        ["Race/ethnicity: Non-Hispanic Black", "10.5%", "10.6%", ""],
        ["Race/ethnicity: Other/Multiracial", "6.9%", "9.5%", ""],
        ["Hypertension, yes", "30.4%", "33.5%", "0.018"],
        ["Diabetes, yes", "8.9%", "12.0%", "<0.001"],
        ["Stroke, yes", "2.6%", "2.7%", "0.696"],
        ["Depression (PHQ-9 \u226510), yes", "5.7%", "6.0%", "0.652"],
    ],
    widths=[5.6, 3.6, 3.6, 1.8])
para(doc, "Continuous variables are mean (SD) for age and median (IQR) otherwise; "
     "categorical variables are weighted column percentages. The n row lists the "
     "unrestricted unweighted cohort; the complete-case counts used for modeling are given "
     "in Additional file 4. P values are survey-adjusted Wald tests (continuous) and "
     "design-adjusted chi-square tests (categorical). PIR, poverty-to-income ratio; BMI, "
     "body mass index.", size=9.5, italic=True)

heading(doc, "Predictor effects in the derivation cohort", 2)
para(doc, "The refit model retained age, race/ethnicity, PIR, BMI, hypertension, diabetes, "
     "stroke, and depression. Each additional year of age carried OR 1.067 (95% CI "
     "1.058\u20131.076), Non-Hispanic Black men OR 1.733 (1.335\u20132.244) versus Non-Hispanic "
     "White men, each 1 kg/m\u00b2 BMI OR 1.036 (1.018\u20131.054), and depressive symptoms OR "
     "4.225 (3.066\u20135.774); hypertension, diabetes, stroke, and PIR added no discriminative "
     "information in the adjusted model. MICE-pooled estimates were directionally "
     "consistent (Additional file 1); the age spline was linear (P for nonlinearity "
     "0.294; Additional file 5).")

para(doc, "The frozen full-model equation was:")
para(doc, "logit(P) = \u22127.8153 + 0.0647\u00b7Age \u2212 0.1274\u00b7MA \u2212 0.1349\u00b7OH + 0.5501\u00b7NHB + "
     "0.0493\u00b7Other/MR \u2212 0.0409\u00b7PIR + 0.0354\u00b7BMI + 0.1810\u00b7Hypertension + 0.0397\u00b7Diabetes "
     "+ 0.3017\u00b7Stroke + 1.4411\u00b7Depression.", italic=True)
para(doc, "The corresponding nomogram for the full model is shown in Fig. 1.")

heading(doc, "Discrimination and calibration", 2)
para(doc, "Derivation apparent AUC was 0.806; bootstrap optimism-corrected AUC 0.800 "
     "(optimism 0.005). Validation AUC was 0.803 (95% CI 0.784\u20130.823), slope 0.963 "
     "(0.872\u20131.054), intercept 0.218 (\u22120.009\u20130.444), O/E 1.283, Brier 0.0666, Brier "
     "skill 0.093, Emax 0.2453, ICI 0.00090. The Emax was localized to a sparse extreme "
     "high-risk tail; the small ICI indicates that overall calibration was preserved across "
     "the clinically relevant probability range, and this tail-localized deviation did not "
     "alter the risk ranking. The Hosmer\u2013Lemeshow statistic was \u03c7\u00b2 = "
     "63.31, P < 0.001; given the large sample, this was read with the calibration curves "
     "and slope rather than in isolation (Fig. 2, Additional file 6).")

heading(doc, "Incremental value and parsimonious model", 2)
para(doc, "The model ladder from age alone to the full model is presented in Additional "
     "file 7. The age-only model reached a validation AUC of 0.782; the full model "
     "reached 0.803, a validation \u0394AUC of 0.021 relative to age alone. Relative to the "
     "age-only model, the full model reclassified 49.8% of events upward and 75.0% of "
     "non-events downward; IDI was 0.030 (0.022\u20130.038) and NRI was 0.496 "
     "(0.414\u20130.575) (Additional file 8). A parsimonious P2 model containing age, "
     "race/ethnicity, BMI, and depression reached a validation AUC of 0.799, within 0.004 "
     "of the full model.")

heading(doc, "Sensitivity analyses", 2)
para(doc, "Results were stable across sensitivity analyses (Additional file 2). The "
     "MICE-pooled AUC was 0.804 (0.803\u20130.806) with consistent ORs; excluding "
     "borderline/prediabetes left the null diabetes estimate unchanged; alternative ISI "
     "mapping and the severe ISI \u22658 outcome (AUC 0.840) retained the same age, "
     "Non-Hispanic Black, and depression effects; recalibration changed the Brier score "
     "only marginally (0.0666 \u2192 0.0661); no subgroup interaction reached FDR <0.05. "
     "A restricted refit on men aged \u226540 (derivation 4,448 participants, 373 events; "
     "validation 4,275 participants, 485 events) yielded validation AUC 0.742, slope "
     "0.908, intercept 0.112, O/E 1.28, and Brier 0.094, with coefficient directions and "
     "significance patterns preserved (depression OR 4.50, Non-Hispanic Black 1.87, BMI "
     "1.041, age 1.070); the full-sample model was retained for precision, and clinical "
     "application is restricted to men aged \u226540. In the "
     "100-replicate simulation, a 10% false-negative label loss preserved AUC 0.805 "
     "(0.797\u20130.810) and key ORs, whereas symmetric non-differential flipping attenuated "
     "AUC to 0.612 (0.594\u20130.628) and effects toward the null. Interaction results and "
     "checklists are in Additional file 3.")

heading(doc, "Subgroup performance", 2)
para(doc, "Subgroup AUCs are in Additional file 9. Discrimination was similar across "
     "race/ethnicity (0.756\u20130.823) and lower among men with diabetes (0.688), "
     "hypertension (0.738), and depression (0.740). The 20\u201339 band had only 25 events "
     "(AUC 0.505) and is unstable.")

heading(doc, "Clinical utility", 2)
para(doc, "Across the 6\u201320% threshold range, model net benefit exceeded both treat-all "
     "and treat-none (Fig. 3). At the 10% primary-care referral threshold, net benefit was "
     "0.0299 versus \u22120.0224 for treat-all; per 1,000 men, 216 were evaluated, 31.3 events "
     "missed, and 784 unnecessary assessments avoided (Additional file 10).")

heading(doc, "Pre-pandemic holdout", 2)
para(doc, "In the 2017\u2013March 2020 holdout (partly overlapping the 2017\u20132018 cycle), "
     "4,135 men contributed 409 events (weighted prevalence 7.45%, 95% CI 6.33\u20138.57%); "
     "3,280 complete cases had 328 events (10.00%). The frozen equation retained AUC "
     "0.790 (0.764\u20130.816), slope 0.959 (0.839\u20131.078), intercept 0.385 (0.090\u20130.679), "
     "O/E 1.476, Brier 0.0815, Emax 0.0940, and ICI 0.00191; MICE pooling gave AUC "
     "0.793. The positive intercept and O/E >1 indicate similar mild underprediction to "
     "validation, while the slope near 1.0 preserved ranking. Among men aged 40+ "
     "(2,321; 312 events), AUC was 0.741 (0.713\u20130.768), slope 0.976; the 20\u201339 group "
     "had 16 events and was uninterpretable.")

# ---------------- Discussion
heading(doc, "Discussion", 1)

para(doc, "In a resource-limited community health setting, this tool would operate in "
     "three steps. (1) A community health worker or primary-care nurse records age, "
     "self-reported race/ethnicity, measured BMI, and the PHQ-9 already collected for "
     "depression screening. (2) The parsimonious nomogram produces a risk percentage in "
     "under a minute, without venipuncture or urodynamic equipment. (3) Men above the 10% "
     "referral threshold are directed to a continence specialist for focused history and "
     "possible urodynamics; those below are re-screened at routine follow-up. The frozen "
     "equation retained moderate discrimination and ranking in temporal validation and "
     "the holdout (AUC 0.803 and 0.790; slopes 0.963 and 0.959). The positive intercept "
     "and O/E >1 indicate mild underprediction rather than failed ranking; only local "
     "intercept recalibration would be needed before deployment.")

para(doc, "For practical deployment, the parsimonious P2 model\u2014age, race/ethnicity, BMI, "
     "and depression\u2014is the most actionable version. Its validation AUC (0.799) was "
     "within 0.004 of the full model, yet it needs only a brief questionnaire and "
     "measured height and weight: no blood test, imaging, or specialist investigation. "
     "Age, BMI, and race/ethnicity are already recorded, and the PHQ-9 takes under "
     "30 seconds in the waiting room, suiting community screening and primary-care triage.")

para(doc, "Unlike machine-learning prediction tools that require specialist software or a "
     "web-based calculator, this nomogram can be scored manually on paper during a "
     "waiting-room encounter and uses no laboratory parameter. In settings with limited "
     "digital infrastructure, this laboratory-free and software-free design is a "
     "deployment requirement rather than a methodological limitation.")

para(doc, "Decision-curve analysis quantifies this clinical efficiency. At a 10% threshold, "
     "applying the parsimonious model to 1,000 validation men would refer 216 for further "
     "assessment, avoid 784 unnecessary evaluations, and "
     "miss 31.3 moderate-to-severe UI events. The threshold can be set by local practice. "
     "At the community level, the 10% cutoff is a pragmatic balance: it retains the "
     "majority of moderate-to-severe cases while keeping referral volume within limited "
     "continence-specialist capacity. Lower thresholds would raise sensitivity but generate "
     "a referral load difficult to sustain in under-resourced settings; higher thresholds "
     "would reduce workload at the cost of missing a larger share of symptomatic men. "
     "This efficiency distinguishes the tool from postoperative "
     "continence predictors that depend on urodynamic or imaging confirmation; it is an "
     "initial screening aid, not a substitute for clinical examination or urodynamic "
     "testing.")

para(doc, "Depressive symptoms carried the largest adjusted effect (OR 4.225, 95% CI "
     "3.066\u20135.774), extending earlier male-specific NHANES work to a prediction "
     "setting.[4] The cross-sectional design cannot establish direction\u2014shared "
     "pathways, reduced activity or sleep disturbance, or reverse causation from leakage "
     "are all compatible\u2014and depressed mood may "
     "alter symptom appraisal and recall, so the coefficient should not be read causally. "
     "Regardless of direction, a high waiting-room PHQ-9 score is a low-cost, actionable "
     "trigger to attend to both continence and mental health in the same encounter. "
     "Non-Hispanic Black men had OR 1.733 "
     "(1.335\u20132.244) versus Non-Hispanic White men, consistent with reported racial "
     "disparities;[22] the poverty-to-income ratio carried a modest inverse coefficient "
     "(OR 0.960 per unit). These patterned differences indicate that male UI risk is "
     "distributed along socioeconomic and racial lines, and a community-level screening "
     "tool can help identify men in underserved populations who would otherwise remain "
     "unreferred; deployment should monitor whether model-guided referral narrows or "
     "widens these disparities. BMI tracked prior obesity correlates of male UI,[3] while "
     "age dominated discriminative performance as expected from the steep age gradient.",
     cite=True)

para(doc, "The small \u0394AUC over age alone (0.021) does not mean the other predictors are "
     "uninformative: NRI 0.496 (95% CI 0.414\u20130.575) indicates nearly half of individuals "
     "were reclassified to more appropriate strata, and IDI 0.030 (0.022\u20130.038) confirms "
     "a supported improvement in discriminatory slope. For a population-level tool, its "
     "value lies in distinguishing higher- from lower-risk men within the same age band, "
     "which an age-only model cannot do.")

para(doc, "The temporal validation framework serves a specific public-health purpose rather "
     "than being a methodological formality: it indicates that a zero-cost screening "
     "instrument developed on 2007\u20132012 population characteristics remained transportable "
     "to the later 2013\u20132018 and 2017\u2013March 2020 samples, despite shifts in age "
     "structure and obesity prevalence. For an instrument intended for ongoing community "
     "screening, where the underlying population is not static, this cross-period "
     "preservation of discrimination and ranking is the minimum reliability standard.")

para(doc, "Several limitations apply. First, this is within-source temporal validation "
     "rather than independent external validation: the derivation and evaluation samples "
     "share the same NHANES survey frame, and the 2017\u2013March 2020 holdout partly overlaps "
     "the 2017\u20132018 validation cycle, which limits its independence; replication in an "
     "independent electronic medical record or prospective primary-care "
     "sample is required before threshold-based deployment. Second, the repeated "
     "cross-sectional design identifies "
     "prevalent high-risk men rather than incident onset, and no causal inference follows "
     "from the adjusted associations. Third, UI frequency and amount were self-reported; "
     "the label-flip simulation showed a 10% false-negative loss preserved AUC and key "
     "ORs, whereas symmetric non-differential error attenuated effects toward the null, "
     "the expected pattern; differential under-reporting among older or depressed men "
     "cannot be reproduced from these data.")

para(doc, "Fourth, the Sandvik index was developed and validated against 48-hour pad "
     "weighing in women; its measurement properties in men have not been directly "
     "re-assessed against objective leakage. Applying it to men is a pragmatic choice "
     "dictated by the available NHANES instrument, and severity bands should be read as "
     "a screening threshold rather than a precise clinical grading. The "
     "model\u2019s core output\u2014risk ranking and threshold stratification\u2014does not depend on "
     "absolute grading precision: AUC 0.803 and slope 0.963 hold at the relative-ordering "
     "level, so even if the index mislabels moderate as mild in some men, the high-risk "
     "tail remains ordered first. Fifth, residual confounding remains possible: prior "
     "prostate/pelvic surgery, smoking, chronic cough or COPD, constipation, UTI "
     "history, functional limitation, and medications (including diuretics) were not "
     "available consistently across cycles. Sixth, later cohorts were older and more "
     "obese, which the positive intercept reflects. Seventh, the validation AUC "
     "(0.803) includes the 20\u201339 band, which contributed only 25 events "
     "(AUC 0.505) and a large low-risk denominator. Within the target deployment "
     "population (men aged \u226540), discrimination was more modest (validation AUC 0.724 at "
     "40\u201359 years and 0.644 at \u226560 years; holdout AUC 0.741 among men \u226540). Lower "
     "subgroup point estimates were observed in men with diabetes (0.688), hypertension "
     "(0.738), and depression (0.740); estimates in the smallest strata\u2014depression "
     "(81 events), Other/Multiracial (33), Other Hispanic (44), and the 20\u201339 band (25)"
     "\u2014are imprecise and should be read as exploratory, and no interaction reached FDR "
     "significance (Additional file 3). The "
     "older holdout slope was near unity (0.976), with mild underprediction persisting; the "
     "model is a risk-stratification aid, not a standalone diagnostic test, and should "
     "not screen men aged 20\u201339. Despite these limits, complete-case and MICE "
     "analyses agreed; alternative outcome and mapping analyses were consistent, and "
     "discrimination held in the holdout.")

# ---------------- Conclusions
heading(doc, "Conclusions", 1)
para(doc, "This derivation-stage risk-stratification model for moderate-to-severe UI was "
     "developed in community-dwelling US men and retained its discrimination and ranking "
     "performance across later NHANES cycles and a pre-pandemic holdout. The intended "
     "deployment population is men aged \u226540; men aged 20\u201339 were retained in "
     "development for precision but are outside the model\u2019s clinical range. With no "
     "laboratory or imaging requirement, the parsimonious version provides a zero-cost "
     "initial screening tool for primary care and community health settings, pending "
     "replication in an independent prospective cohort with urodynamic confirmation and "
     "longitudinal follow-up, and local recalibration before deployment.")

# ---------------- List of abbreviations
heading(doc, "List of abbreviations", 1)
para(doc, "AUC, area under the receiver-operating characteristic curve; BMI, body mass "
     "index; CI, confidence interval; DCA, decision-curve analysis; IDI, integrated "
     "discrimination improvement; ICS, International Continence Society; ISI, Incontinence "
     "Severity Index; LASSO, least absolute shrinkage and selection operator; MICE, "
     "multiple imputation by chained equations; NHB, Non-Hispanic Black; NHW, Non-Hispanic "
     "White; NHANES, National Health and Nutrition Examination Survey; NRI, net "
     "reclassification improvement; OR, odds ratio; PHQ-9, Patient Health Questionnaire-9; "
     "PIR, poverty-to-income ratio; PSU, primary sampling unit; RCS, restricted cubic "
     "spline; UI, urinary incontinence.")

# ---------------- Declarations
heading(doc, "Declarations", 1)

def decl_head(text):
    para(doc, text, bold=True, space_after=2, space_before=6)

decl_head("Ethics approval and consent to participate")
para(doc, "The original NHANES protocols were approved by the National Center for Health "
     "Statistics Research Ethics Review Committee, and all participants provided written "
     "informed consent. The present secondary analysis used only de-identified, publicly "
     "available NHANES data; it involved no direct patient contact, clinical intervention, "
     "or re-identification, and local institutional review board review was therefore not "
     "required. All procedures were performed in accordance with the 1964 Declaration of "
     "Helsinki and its later amendments.")

decl_head("Consent for publication")
para(doc, "Not applicable. This study contains no individual person\u2019s data in any form.")

decl_head("Availability of data and materials")
para(doc, "The datasets analysed during the current study are publicly available from the "
     "National Center for Health Statistics repository, https://wwwn.cdc.gov/nchs/nhanes/ "
     "[23]. The analysis code and variable mapping dictionary are archived in the public "
     "GitHub repository release: Project name NHANES-UI-prediction-model, archived version "
     "v1.0.0, platform independent, R programming language, released under CC-BY-4.0, "
     "https://github.com/tyx52128/NHANES-UI-prediction-model/releases/tag/v1.0.0. Raw "
     "NHANES survey records are not redistributed and remain subject to NCHS data-use "
     "policies.")

decl_head("Competing interests")
para(doc, "The authors declare that they have no competing interests.")

decl_head("Funding")
para(doc, "This research received no specific grant from any funding agency in the public, "
     "commercial, or not-for-profit sectors.")

decl_head("Authors\u2019 contributions")
para(doc, "Y. Tang: conceptualization, methodology, software, formal analysis, investigation, "
     "data curation, writing\u2014original draft, writing\u2014review and editing. Y. Tan: "
     "validation, writing\u2014review and editing. C. Ren: validation, writing\u2014review and "
     "editing. All authors commented on previous versions of the manuscript and read and "
     "approved the final manuscript.")

decl_head("Acknowledgements")
para(doc, "The authors thank the National Center for Health Statistics for designing, "
     "conducting, and making publicly available the National Health and Nutrition "
     "Examination Survey. No additional acknowledgments apply.")

decl_head("Use of artificial intelligence")
para(doc, "During manuscript preparation, an AI language model [name, version, and date of "
     "use to be completed by the authors] was used solely to assist with language polishing "
     "and structural feedback on an early draft. The tool was not used to generate "
     "hypotheses, analyze data, or draft the Discussion. All outputs were reviewed against "
     "the source data and references, and the authors take full responsibility for the "
     "accuracy and integrity of the published work.")

# ---------------- References (Vancouver)
heading(doc, "References", 1)
refs = [
    "1. Markland AD, Richter HE, Fwu C-W, Eggers P, Kusek JW. Prevalence and trends of urinary incontinence in adults in the United States, 2001 to 2008. J Urol. 2011;186(2):589-93. doi:10.1016/j.juro.2011.03.114.",
    "2. Tikkinen KAO, Agarwal A, Griebling TL. Epidemiology of male urinary incontinence. Curr Opin Urol. 2013;23(6):502-8. doi:10.1097/MOU.0b013e328364f520.",
    "3. Li D, Xu Y, Nie Q, Li Y, Mao G. Predictors of urinary incontinence between abdominal obesity and non-obese male adults. Postgrad Med. 2017;129(7):747-55. doi:10.1080/00325481.2017.1357419.",
    "4. Wu S, Wu F. Association of urinary incontinence with depression among men: a cross-sectional study. BMC Public Health. 2023;23:944. doi:10.1186/s12889-023-15961-9.",
    "5. Ye C, Huang W, Liu Y, Chen G, Du S, Li K. Associations between metabolic score for visceral fat and urinary incontinence among US adult women: a population-based cross-sectional study. BMC Public Health. 2025;25:932. doi:10.1186/s12889-025-21966-3.",
    "6. Zhang J, Zhou S. Predicting depression risk in COPD patients: a model based on NHANES 2007-2012 data. BMC Public Health. 2025;25:2110. doi:10.1186/s12889-025-23342-7.",
    "7. Abrams P, Cardozo L, Fall M, Griffiths D, Rosier P, Ulmsten U, et al. The standardisation of terminology of lower urinary tract function: report from the Standardisation Sub-committee of the International Continence Society. Neurourol Urodyn. 2002;21(2):167-78. doi:10.1002/nau.10052.",
    "8. Sandhu JS, Breyer B, Comiter C, Eastham JA, Gomez C, Kirages DJ, et al. Incontinence after prostate treatment: AUA/SUFU guideline. J Urol. 2019;202(2):369-78.",
    "9. Ginsberg DA, Boone TB, Cameron AP, et al. The AUA/SUFU guideline on adult neurogenic lower urinary tract dysfunction: diagnosis and evaluation. J Urol. 2021;206(5):1097-105.",
    "10. Collins GS, Moons KGM, Dhiman P, et al. TRIPOD+AI statement: updated guidance for reporting clinical prediction models that use regression or machine learning methods. BMJ. 2024;385:e078378. doi:10.1136/bmj-2023-078378.",
    "11. von Elm E, Altman DG, Egger M, et al. The Strengthening the Reporting of Observational Studies in Epidemiology (STROBE) statement: guidelines for reporting observational studies. PLoS Med. 2007;4:e297. doi:10.1371/journal.pmed.0040297.",
    "12. Zipf G, Chiappa M, Porter KS, Ostchega Y, Lewis BG, Dostal J. National Health and Nutrition Examination Survey: Plan and Operations, 1999-2010. Vital Health Stat 1. 2013;(56):1-37.",
    "13. Sandvik H, Hunskaar S, Seim A, Hermstad R, Vanvik A, Bratt H. Validation of a severity index in female urinary incontinence and its implementation in an epidemiological survey. J Epidemiol Community Health. 1993;47(6):497-9. doi:10.1136/jech.47.6.497.",
    "14. Kroenke K, Spitzer RL, Williams JBW. The PHQ-9: validity of a brief depression severity measure. J Gen Intern Med. 2001;16(9):606-13. doi:10.1046/j.1525-1497.2001.016009641.x.",
    "15. Riley RD, Snell KIE, Ensor J, et al. Calculating the sample size required for developing a clinical prediction model. BMJ. 2020;368:m441. doi:10.1136/bmj.m441.",
    "16. Tibshirani R. Regression shrinkage and selection via the lasso. J R Stat Soc Series B. 1996;58:267-88.",
    "17. van Buuren S. Flexible imputation of missing data. 2nd ed. Boca Raton: Chapman & Hall/CRC; 2018.",
    "18. Steyerberg EW, Vickers AJ, Cook NR, et al. Assessing the performance of prediction models: a framework for traditional and novel measures. Epidemiology. 2010;21(1):128-38. doi:10.1097/EDE.0b013e3181c30fb2.",
    "19. Vickers AJ, Elkin EB. Decision curve analysis: a novel method for evaluating prediction models. Med Decis Making. 2006;26(6):565-74. doi:10.1177/0272989X06295361.",
    "20. Pencina MJ, D\u2019Agostino RB Sr, D\u2019Agostino RB Jr, Vasan RS. Evaluating the added predictive ability of a new marker: from area under the ROC curve to reclassification and beyond. Stat Med. 2008;27(2):157-72. doi:10.1002/sim.2929.",
    "21. Moons KGM, Damen JAA, Kaul T, et al. PROBAST+AI: an updated quality, risk of bias, and applicability assessment tool for prediction models using regression or artificial intelligence methods. BMJ. 2025;388:e082505. doi:10.1136/bmj-2024-082505.",
    "22. Cao C, Zhang C, Sriskandarajah C, Xu T, Gotto G, Sutcliffe S, et al. Trends and racial disparities in the prevalence of urinary incontinence among men in the USA, 2001-2020. Eur Urol Focus. 2022;8(6):1758-67. doi:10.1016/j.euf.2022.04.015.",
    "23. National Center for Health Statistics. National Health and Nutrition Examination Survey (NHANES), 2007-2018 and 2017-March 2020. Hyattsville, MD: U.S. Department of Health and Human Services. https://wwwn.cdc.gov/nchs/nhanes/. Accessed 12 Dec 2026.",
]
for r in refs:
    add_ref(doc, r)

# ---------------- Additional files list
heading(doc, "Additional files", 1)
af_list = [
    ("Additional file 1", "Complete-case and MICE-pooled regression odds ratios in the "
     "derivation cohort (CSV)."),
    ("Additional file 2", "Sensitivity analyses and outcome-misclassification simulation "
     "(CSV)."),
    ("Additional file 3", "Subgroup interaction tests (Benjamini\u2013Hochberg FDR), "
     "completed TRIPOD+AI and STROBE checklists, and the PROBAST+AI risk-of-bias and "
     "applicability assessment (CSV; combined in Supplementary Information DOCX)."),
    ("Additional file 4", "Flow diagram of participant selection from NHANES 2007\u20132018 "
     "through complete-case derivation and validation cohorts, with the supplementary "
     "pre-pandemic holdout shown in the dashed box (PNG/PDF; embedded in Supplementary "
     "Information DOCX)."),
    ("Additional file 5", "Restricted cubic spline association between age and the odds "
     "ratio for moderate-to-severe UI in the derivation cohort (PNG/PDF; embedded in "
     "Supplementary Information DOCX)."),
    ("Additional file 6", "Discrimination and calibration metrics by cohort (CSV)."),
    ("Additional file 7", "Model ladder from age-only to full and parsimonious models "
     "(CSV)."),
    ("Additional file 8", "Net reclassification improvement (NRI) and integrated "
     "discrimination improvement (IDI) with bootstrap 95% confidence intervals (CSV)."),
    ("Additional file 9", "Subgroup AUCs in the validation cohort (CSV)."),
    ("Additional file 10", "Decision-curve thresholds and numbers evaluated, missed, and "
     "avoided per 1,000 men (CSV)."),
]
for tag, desc in af_list:
    p = doc.add_paragraph()
    p.paragraph_format.space_after = Pt(4)
    r1 = p.add_run(tag + ". "); _set_run(r1, size=10.5, bold=True)
    r2 = p.add_run(desc); _set_run(r2, size=10.5)

# ---------------- Figure legends
heading(doc, "Figure legends", 1)
caps = [
    ("Fig. 1", "Nomogram for the full prediction model of moderate-to-severe UI in "
     "community-dwelling men. Points are read for each predictor, summed as Total Points, "
     "and converted to predicted probability on the probability axis. NHW, Non-Hispanic "
     "White (reference); NHB, Non-Hispanic Black; MA, Mexican American; OH, Other "
     "Hispanic; Other, Other/Multiracial. Example: a 60-year-old Non-Hispanic Black man "
     "with BMI 30 kg/m\u00b2, PIR 3, no hypertension, diabetes, or stroke, and depressive "
     "symptoms corresponds to a predicted probability of approximately 27%"),
    ("Fig. 2", "Calibration curves in the derivation, validation, and pre-pandemic holdout "
     "cohorts. The diagonal dashed line represents perfect calibration; observed versus "
     "predicted probabilities are shown with loess smoothers. Shading marks the "
     "high-risk tail in which the maximum calibration error occurred; this tail-localized "
     "error does not alter the overall risk ordering. Rug marks "
     "validation predicted probabilities, and the arrow indicates the highest-decile "
     "validation point"),
    ("Fig. 3", "Decision-curve analysis across 0\u201330% threshold probability in the "
     "derivation, validation, and holdout cohorts. Red dashed lines: treat-all; cyan "
     "solid line: treat-none; shaded band: clinically relevant 6\u201320% threshold range; "
     "vertical dotted lines mark the 6% and 20% thresholds. Near the 6% threshold the "
     "model curve approaches treat-all; separation between the model and treat-all "
     "widens at thresholds of 10% and above"),
]
for tag, text in caps:
    p = doc.add_paragraph()
    p.paragraph_format.space_after = Pt(6)
    r1 = p.add_run(tag + " "); _set_run(r1, size=10.5, bold=True)
    r2 = p.add_run(text); _set_run(r2, size=10.5)

doc.save(OUT_MAIN)
print("saved main:", OUT_MAIN)
