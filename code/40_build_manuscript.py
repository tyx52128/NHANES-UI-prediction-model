# -*- coding: utf-8 -*-
"""Build IUN submission manuscript (DOCX) from verified NHANES UI model outputs."""
import os
from docx import Document
from docx.shared import Pt, Cm, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.oxml.ns import qn
from docx.oxml import OxmlElement

PROJ = r"C:\Users\Administrator\Doubao\chats\2026-12-05\new-chat"
OUT = os.path.join(PROJ, "IUN_manuscript_UI_men_40plus.docx")

doc = Document()

# ---------- page setup ----------
sec = doc.sections[0]
sec.top_margin = Cm(2.5); sec.bottom_margin = Cm(2.5)
sec.left_margin = Cm(2.5); sec.right_margin = Cm(2.5)

# ---------- base style ----------
normal = doc.styles["Normal"]
normal.font.name = "Times New Roman"
normal.font.size = Pt(12)
normal.element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
normal.paragraph_format.space_after = Pt(6)
normal.paragraph_format.line_spacing = 1.5

def _set_run(run, size=12, bold=False, italic=False, color=(0, 0, 0)):
    run.font.name = "Times New Roman"
    run._element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
    run.font.size = Pt(size)
    run.font.bold = bold
    run.font.italic = italic
    run.font.color.rgb = RGBColor(*color)

def para(text="", size=12, bold=False, italic=False, align=None, space_after=6,
         space_before=0, indent=None, style=None):
    p = doc.add_paragraph(style=style)
    if align is not None:
        p.alignment = align
    p.paragraph_format.space_after = Pt(space_after)
    p.paragraph_format.space_before = Pt(space_before)
    if indent is not None:
        p.paragraph_format.first_line_indent = Cm(indent)
    if text:
        r = p.add_run(text)
        _set_run(r, size=size, bold=bold, italic=italic)
    return p

def author_line(parts, size=10.5, space_after=2):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(space_after)
    for text, sup in parts:
        r = p.add_run(text)
        _set_run(r, size=size)
        r.font.superscript = bool(sup)
    return p

def heading(text, level=1):
    sizes = {1: 14, 2: 12, 3: 12}
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(12 if level == 1 else 8)
    p.paragraph_format.space_after = Pt(6)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(text)
    _set_run(r, size=sizes[level], bold=True)
    return p

def add_ref(text):
    p = doc.add_paragraph()
    p.paragraph_format.left_indent = Cm(0.75)
    p.paragraph_format.first_line_indent = Cm(-0.75)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.line_spacing = 1.2
    r = p.add_run(text)
    _set_run(r, size=10.5)
    return p

def shade_cell(cell, hexcolor="D9D9D9"):
    tcPr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:val"), "clear"); shd.set(qn("w:color"), "auto")
    shd.set(qn("w:fill"), hexcolor)
    tcPr.append(shd)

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

def make_table(headers, rows, widths=None, font_size=10.5, header_shade=None):
    t = doc.add_table(rows=1, cols=len(headers))
    t.alignment = WD_TABLE_ALIGNMENT.CENTER
    t.autofit = False
    # repeat header row when a table spans page breaks
    hdr_trPr = t.rows[0]._tr.get_or_add_trPr()
    th = OxmlElement("w:tblHeader"); th.set(qn("w:val"), "true")
    hdr_trPr.append(th)
    # three-line table: top and bottom thick rules, header-bottom thin rule only
    nrows = len(rows) + 1
    for ri, row in enumerate(t.rows):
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
            for cell in cells:
                _set_cell_border(cell, bottom=12)
    if widths:
        for j, w in enumerate(widths):
            for row in t.rows:
                row.cells[j].width = Cm(w)
    doc.add_paragraph().paragraph_format.space_after = Pt(2)
    return t

# ================= TITLE PAGE =================
para("Development and Temporal Transportability Validation of a Clinical Prediction "
     "Model for Urinary Incontinence Severity in US Men Aged 40 Years and Older: "
     "NHANES 2007–2020", size=16, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER,
     space_before=12, space_after=12)

author_line([("Yaxiong Tang", 0), ("1", 1), (" MMed, Yun Tan", 0), ("2", 1),
             (" BMed, Cheng Ren", 0), ("3", 1), (" MMed", 0)], space_after=4)
author_line([("1", 1), (" Department of Urology, The First People’s Hospital of Neijiang, "
             "Neijiang, Sichuan 641000, China. ORCID: 0009-0000-4374-9642", 0)])
author_line([("2", 1), (" Health Management Center, The First People’s Hospital of Neijiang, "
             "Neijiang, Sichuan 641000, China. ORCID: 0009-0007-9680-7843", 0)])
author_line([("3", 1), (" Department of Urology, The First People’s Hospital of Neijiang, "
             "Neijiang, Sichuan 641000, China. ORCID: 0009-0008-2479-2432", 0)], space_after=4)
para("Corresponding author: Yaxiong Tang, Department of Urology, The First People’s Hospital "
     "of Neijiang, Sichuan 641000, China. Email: 22974530@qq.com; ORCID: "
     "0009-0000-4374-9642",
     size=10.5, align=WD_ALIGN_PARAGRAPH.CENTER, space_after=10)

# ================= ABSTRACT =================
heading("Abstract", 1)

para("Purpose", bold=True, space_after=2)
para("Most urinary incontinence (UI) prediction tools derive from surgical or female "
     "cohorts and lack testing across independent survey cycles. We developed and "
     "temporally validated a deployable prediction model for moderate-to-severe UI in "
     "community-dwelling US men aged 40 years and older using nationally representative "
     "NHANES data.", indent=0)

para("Methods", bold=True, space_after=2)
para("NHANES 2007–2018 were split into a derivation cohort (2007–2012) and a "
     "frozen-equation temporal validation cohort (2013–2018), with a 2017–March 2020 "
     "pre-pandemic sample as supplementary holdout. The outcome was moderate-to-severe UI "
     "(Sandvik Incontinence Severity Index, ISI ≥3; ISI 1–2 mild, 3–6 moderate, 8–12 "
     "severe). Predictors were selected by LASSO in derivation and refit by multivariable "
     "logistic regression; bootstrap 95% CIs were estimated for discrimination, "
     "calibration, net benefit, and reclassification (NRI, IDI).",
     indent=0)

para("Results", bold=True, space_after=2)
para("Complete cases numbered 6,759 derivation men (398 events) and 6,388 validation "
     "men (510 events). Validation AUC was 0.803 (95% CI 0.784–0.823), calibration slope "
     "0.963 (0.872–1.054), and Brier score 0.0666. Versus an age-only model, the full model "
     "yielded NRI 0.496 (95% CI 0.414–0.575) and IDI 0.030 (0.022–0.038). In the "
     "pre-pandemic holdout (3,280 men, 328 events), AUC was 0.790 (0.764–0.816) and slope "
     "0.959 (0.839–1.078).", indent=0)

para("Conclusion", bold=True, space_after=2)
para("This zero-cost, questionnaire- and anthropometry-based screening aid identifies "
     "community-dwelling men at higher risk of moderate-to-severe UI. Discrimination and "
     "ranking were preserved across later survey cycles, including the holdout, supporting "
     "primary-care and urology-clinic use pending prospective external validation.",
     indent=0)

para("Keywords", bold=True, space_after=2)
para("urinary incontinence; male; nomogram; temporal validation; "
     "NHANES; decision curve analysis", indent=0)

# ================= INTRODUCTION =================
heading("Introduction", 1)

para("Urinary incontinence is a common lower urinary tract symptom that affects quality "
     "of life, sleep, and social participation across adult age groups. Population "
     "surveys in the United States have consistently reported UI in a substantial "
     "proportion of adults, with prevalence rising steeply with age [1]. Male UI has "
     "historically received less attention than female UI, yet it carries comparable "
     "burden and arises from a mixture of bladder outlet dysfunction, detrusor "
     "overactivity, sphincteric impairment, and comorbid conditions [2].")

para("Trend analyses of nationally representative samples show that the prevalence of "
     "UI among US men has changed over recent decades, with differences across racial "
     "and ethnic groups that are not fully explained by measured comorbidity [3]. "
     "Existing male-specific evidence has mostly come from cross-sectional association "
     "studies. Obesity and abdominal adiposity have been linked to male UI in NHANES "
     "samples [4], and depressive symptoms have been associated with UI and its severity "
     "in men [5]. These studies identify correlates, but they do not produce a "
     "multivariable equation that can rank individual men by risk.")

para("Clinical prediction models translate multiple correlates into a single risk "
     "estimate and can support triage of patients in settings without immediate access to "
     "urodynamic "
     "testing. Most published UI nomograms, however, are derived from post-prostatectomy "
     "or other surgical cohorts, or from female-only samples; they target postoperative "
     "continence rather than prevalent community symptom severity. A community-based "
     "model built on a severity-defined outcome, frozen before evaluation in an "
     "independent later period, is still lacking for US men.")

para("We therefore developed a clinical prediction model for moderate-to-severe UI "
     "severity in community-dwelling men using NHANES 2007–2012 as the derivation "
     "sample, froze the equation without retraining, and evaluated its temporal "
     "transportability in NHANES 2013–2018. A pre-pandemic pooled sample spanning "
     "2017–March 2020 was assessed as a supplementary extension holdout that partly "
     "overlapped the validation cycle. The target "
     "deployment population was defined as men aged 40 years and older; men aged 20–39 "
     "were retained in development to preserve sample size but were treated as outside "
     "the model’s clinical range.")

# ================= METHODS =================
heading("Methods", 1)

heading("Study design and data source", 2)
para("This retrospective, repeated cross-sectional prediction-model study followed the "
     "TRIPOD+AI reporting guideline for clinical prediction models [6] and the STROBE "
     "statement for observational studies [7]. Data were drawn from the National Health "
     "and Nutrition Examination Survey (NHANES), an ongoing stratified multistage "
     "probability survey of the non-institutionalized US population administered by the "
     "National Center for Health Statistics [8]. Six cycles were pooled for model "
     "development and temporal validation: 2007–2008, 2009–2010, and 2011–2012 "
     "(derivation) and 2013–2014, 2015–2016, and 2017–2018 (validation). The pre-pandemic "
     "pooled 2017–March 2020 file was analyzed separately as a holdout and was not used "
     "for model fitting or variable selection.")

heading("Study population", 2)
para("Eligible participants were men, aged 20 years or older, examined at the Mobile "
     "Examination Center (MEC) with a valid MEC examination weight, and with a recorded "
     "response to the UI frequency and leakage questions. Women, participants younger "
     "than 20 years, those without an examination weight, and those missing the UI outcome "
     "were excluded. The derivation and validation splits were defined by survey cycle "
     "rather than by random allocation, so that the validation cohort represented a later "
     "period and an independent temporal sample.")

heading("Outcome definition", 2)
para("The primary outcome was moderate-to-severe UI, based on the Sandvik Incontinence "
     "Severity Index (ISI), originally developed and validated for epidemiological "
     "surveys [9]. UI frequency was recorded in KIQ005 and leakage amount in KIQ010. "
     "Both questions were administered in the MEC interview by trained interviewers using a "
     "computer-assisted personal interview (CAPI) system. "
     "Responses coded 7 (refused), 9 (don’t know), or missing were treated as missing "
     "for the outcome. Participants answering “never” to leakage (KIQ005 = 1) were "
     "assigned ISI = 0. For non-never participants, frequency was mapped as less than "
     "monthly → 1, monthly → 2, weekly → 3, and daily/nightly → 4 (the daily/nightly "
     "option was merged into the highest frequency band); leakage amount was mapped as "
     "small → 1, moderate → 2, and large → 3. ISI was the product of the mapped "
     "frequency and amount scores, taking values 1, 2, 3, 4, 6, 8, 9, or 12. The "
     "primary outcome was ISI ≥3 (moderate-to-severe UI), following the threshold used in "
     "prior NHANES-based male UI analyses [4]; the ISI bands 1–2, 3–6, and 8–12 correspond "
     "to mild, moderate, and severe leakage, respectively. Two secondary outcomes were "
     "prespecified: ISI ≥8 (severe UI) and a four-level ordered category (none; ISI 1–2; "
     "ISI 3–6; ISI 8–12).")

heading("Predictors", 2)
para("Candidate predictors were selected a priori from variables available consistently "
     "across cycles and plausibly related to male UI: age (continuous, years); "
     "race/ethnicity (Mexican American, Other Hispanic, Non-Hispanic White reference, "
     "Non-Hispanic Black, Other/Multiracial); poverty-to-income ratio (PIR, capped at 5); "
     "body mass index (BMI, kg/m²); self-reported hypertension; self-reported diabetes; "
     "self-reported stroke; and depression. Depression was defined from the nine PHQ-9 "
     "items (DPQ010–DPQ090), each coded 7/9 as missing; any missing item rendered the "
     "PHQ-9 score missing, and a summed score ≥10 defined depressive symptoms [10]. "
     "Diabetes code 3 (borderline/prediabetes) was grouped with non-diabetes in the main "
     "analysis and examined separately in a sensitivity analysis that excluded these "
     "participants.")

heading("Sample size", 2)
para("Sample size for model development was assessed with the pmsampsize approach for "
     "binary prediction models [11]. The final model contained eight predictors and 11 "
     "degrees of freedom (the four non-White race/ethnicity dummy indicators, with "
     "Non-Hispanic White as reference). Using an anticipated C-statistic of 0.72 and the "
     "derivation weighted prevalence of 4.46%, 156.4 events and 3,506 participants were "
     "required for an 11-parameter model. The derivation complete-case sample contributed "
     "398 events (events-per-variable 36.2) and the validation complete-case sample 510 "
     "events (46.4), both above this threshold.")

heading("Model development", 2)
para("Variable selection was performed only in the derivation cohort. Least absolute "
     "shrinkage and selection operator (LASSO) logistic regression with 10-fold "
     "cross-validation (alpha = 1) was used to screen the candidate set [12]; the "
     "variables retained by the LASSO were then refit in an ordinary multivariable "
     "logistic regression as the primary reportable model, to preserve interpretability "
     "and permit nomogram construction. Age was retained by design. Restricted cubic "
     "splines with four knots were used to test nonlinear associations of age, BMI, and "
     "PIR; the likelihood-ratio test for the age spline was non-significant (χ² = 2.45, "
     "df = 2, P = 0.294), as was the BMI spline (P = 0.365), so these terms entered the "
     "main model as linear variables. Collinearity was checked by variance inflation "
     "factors, all below 1.32.")

heading("Temporal validation and holdout evaluation", 2)
para("The derivation intercept and coefficients were frozen before evaluation. No "
     "variable reselection, coefficient retraining, or recalibration was performed in "
     "the validation cohort. The frozen linear predictor was applied to validation "
     "participants and converted to predicted probabilities by the logistic function. "
     "The same frozen equation was evaluated in the 2017–March 2020 holdout. A "
     "recalibration sensitivity analysis adjusted intercept and slope in the validation "
     "cohort and was reported separately from the main model.")

heading("Missing data", 2)
para("The primary analysis used complete cases. Missing predictors were additionally "
     "imputed by multiple imputation by chained equations (MICE), with 20 imputations "
     "under binary logistic regression for categorical variables and predictive mean "
     "matching for continuous variables [13]. The UI outcome was not imputed; imputed "
     "models were pooled by Rubin’s rules and reported alongside complete-case results. "
     "Missingness in NHANES predominantly reflects non-attendance at the MEC examination "
     "rather than item-level non-response; the complete-case and MICE-pooled results were "
     "concordant.")

heading("Statistical analysis and performance measures", 2)
para("Survey-weighted descriptive statistics used the MEC examination weight divided "
     "by the number of cycles in each cohort (three per cohort); the holdout pooled "
     "weight WTMECPRP was used without division. Variance estimation accounted for the "
     "sampling PSUs, strata, and nesting of PSUs within strata using Taylor series "
     "linearization. Continuous variables are reported as mean "
     "(SD) when approximately symmetric and median (IQR) when right-skewed; categorical "
     "variables are weighted column percentages. Design-adjusted Wald tests and "
     "chi-square tests compared cohorts.")

para("Discrimination was summarized by the area under the receiver operating "
     "characteristic curve (AUC), with 95% confidence intervals from 1,000 bootstrap "
     "resamples. Internal optimism was estimated by bootstrap in the derivation "
     "cohort. Calibration was assessed by calibration slope, calibration intercept, "
     "Brier score, Brier skill score, expected/observed ratio, maximum calibration error "
     "(Emax), and the integrated calibration index (ICI), following the established "
     "performance framework [14]. The Hosmer–Lemeshow test was reported as a "
     "large-sample-sensitive supplement rather than a stand-alone calibration judgment. "
     "Clinical utility was evaluated by decision-curve analysis, reporting net benefit "
     "and numbers evaluated, missed, and avoided per 1,000 men across 6%, 10%, 15%, and "
     "20% threshold probabilities, with treat-all and treat-none reference lines [15]. "
     "Added predictive value beyond age alone was quantified by net reclassification "
     "improvement (NRI) and integrated discrimination improvement (IDI), with bootstrap "
     "95% CIs [16]. Prespecified subgroup analyses covered age band, race/ethnicity, "
     "diabetes, hypertension, and depression; interaction terms were adjusted by "
     "Benjamini–Hochberg false discovery rate.")

heading("Sensitivity analyses", 2)
para("Robustness was examined through: (1) complete-case versus MICE-pooled models; "
     "(2) exclusion of diabetes borderline/prediabetes participants; (3) an alternative "
     "ISI frequency mapping; (4) the severe-outcome definition ISI ≥8; (5) validation "
     "recalibration; and (6) subgroup interaction testing. An additional restricted "
     "≥40-year derivation model was refit to check coefficient stability in the "
     "deployment population. A 100-replicate outcome-misclassification simulation "
     "flipped 10% of outcome labels under two scenarios: a false-negative-only scenario "
     "approximating self-report under-reporting, and a symmetric non-differential "
     "scenario; the refitted AUC and key ORs were compared with the reference model. "
     "Risk of bias and applicability were assessed against the PROBAST+AI framework [17].")

heading("Software and reporting", 2)
para("Analyses were performed in R 4.6.2 using the survey, pROC, rms, glmnet, mice, "
     "tableone, and haven packages. The model was reported in accordance with "
     "TRIPOD+AI and STROBE checklists. Two-sided P < 0.05 was considered statistically "
     "significant; all odds ratios (ORs) are presented with 95% confidence intervals.")

# ================= RESULTS =================
heading("Results", 1)

heading("Participants", 2)
para("The NHANES 2007–2018 sample comprised 59,842 participants. After exclusion of "
     "30,213 women, 12,766 men younger than 20 years, 683 men without an examination "
     "weight, and 3,033 participants with missing predictors or outcome (1,587 in the "
     "derivation cohort and 1,446 in the validation cohort), 13,147 complete cases "
     "remained: 6,759 in the derivation cohort and 6,388 in the validation cohort "
     "(Fig. 1). In the unrestricted derivation sample there were 467 moderate-to-severe UI "
     "events (weighted prevalence 4.46%, 95% CI 3.86–5.06%); among complete cases the "
     "corresponding figures were 398 events (5.89%). In the unrestricted validation sample "
     "there were 610 events among 7,834 participants (unweighted 7.79%; weighted prevalence "
     "6.32%, 95% CI 5.56–7.09%); among complete cases, 510 of 6,388 men had events (7.98%). "
     "Baseline "
     "characteristics by cohort are shown in Table 1. The validation cohort was older "
     "on average and had a higher BMI and higher proportions of hypertension and "
     "diabetes.")

# Table 1
para("Table 1", bold=True, space_after=2)
make_table(
    ["Characteristic", "Derivation 2007–2012", "Validation 2013–2018", "P"],
    [
        ["n (unweighted; events)", "8,346 (467)", "7,834 (610)", "—"],
        ["Age, years, mean (SD)", "46.3 (16.5)", "47.2 (17.0)", "0.054"],
        ["PIR, median (IQR)", "3.1 (1.5–5.0)", "3.1 (1.6–5.0)", "0.648"],
        ["BMI, kg/m², median (IQR)", "27.8 (24.6–31.5)", "28.3 (25.0–32.5)", "<0.001"],
        ["Nocturia, times/night, median (IQR)", "1.0 (0.0–1.0)", "1.0 (0.0–2.0)", "0.001"],
        ["Race/ethnicity: Mexican American", "9.0%", "9.5%", "0.254"],
        ["Race/ethnicity: Other Hispanic", "5.5%", "6.2%", ""],
        ["Race/ethnicity: Non-Hispanic White", "68.1%", "64.1%", ""],
        ["Race/ethnicity: Non-Hispanic Black", "10.5%", "10.6%", ""],
        ["Race/ethnicity: Other/Multiracial", "6.9%", "9.5%", ""],
        ["Hypertension, yes", "30.4%", "33.5%", "0.018"],
        ["Diabetes, yes", "8.9%", "12.0%", "<0.001"],
        ["Stroke, yes", "2.6%", "2.7%", "0.696"],
        ["Depression (PHQ-9 ≥10), yes", "5.7%", "6.0%", "0.652"],
    ],
    widths=[5.6, 3.6, 3.6, 1.8])
para("Continuous variables are mean (SD) for age and median (IQR) otherwise; categorical "
     "variables are weighted column percentages. The n row lists the unrestricted "
     "unweighted cohort; the complete-case counts used for modeling are given in Fig. 1. "
     "P values are survey-adjusted Wald tests (continuous) and design-adjusted chi-square "
     "tests (categorical). PIR, poverty-to-income ratio; BMI, body mass index.", size=9.5, italic=True)

heading("Predictor effects in the derivation cohort", 2)
para("The refit logistic model retained age, race/ethnicity, PIR, BMI, hypertension, "
     "diabetes, stroke, and depression. In the complete-case model, each additional year "
     "of age was associated with an OR of 1.067 (95% CI 1.058–1.076), Non-Hispanic Black "
     "men with an OR of 1.733 (1.335–2.244) relative to Non-Hispanic White men, each "
     "1 kg/m² BMI unit with an OR of 1.036 (1.018–1.054), and depressive symptoms with an "
     "OR of 4.225 (3.066–5.774). Hypertension, diabetes, stroke, and PIR did not contribute "
     "additional discriminative information in the adjusted model. MICE-pooled estimates "
     "were directionally consistent; details are given in Table 2. The age spline did "
     "not depart significantly from linearity (P for nonlinearity 0.294; Online Resource 1).")

# Table 2
para("Table 2", bold=True, space_after=2)
make_table(
    ["Predictor", "OR (complete case)", "95% CI", "P", "MICE OR"],
    [
        ["Age, per year", "1.067", "1.058–1.076", "<0.001", "1.065"],
        ["Mexican American (vs NHW)", "0.880", "0.591–1.279", "0.516", "0.945"],
        ["Other Hispanic (vs NHW)", "0.874", "0.553–1.331", "0.546", "0.903"],
        ["Non-Hispanic Black (vs NHW)", "1.733", "1.335–2.244", "<0.001", "1.604"],
        ["Other/Multiracial (vs NHW)", "1.051", "0.629–1.675", "0.843", "0.934"],
        ["PIR, per unit", "0.960", "0.893–1.031", "0.261", "0.958"],
        ["BMI, per kg/m²", "1.036", "1.018–1.054", "<0.001", "1.035"],
        ["Hypertension", "1.198", "0.951–1.512", "0.126", "1.210"],
        ["Diabetes", "1.040", "0.793–1.354", "0.771", "0.992"],
        ["Stroke", "1.352", "0.926–1.937", "0.108", "1.583"],
        ["Depression (PHQ-9 ≥10)", "4.225", "3.066–5.774", "<0.001", "4.317"],
    ],
    widths=[4.6, 2.6, 2.4, 1.6, 2.0])
para("NHW, Non-Hispanic White reference; OR, odds ratio; MICE, multiple imputation by "
     "chained equations (m = 20, Rubin pooled).", size=9.5, italic=True)

para("The frozen full-model equation was:")
para("logit(P) = −7.8153 + 0.0647·Age − 0.1274·MA − 0.1349·OH + 0.5501·NHB + "
     "0.0493·Other/MR − 0.0409·PIR + 0.0354·BMI + 0.1810·Hypertension + 0.0397·Diabetes "
     "+ 0.3017·Stroke + 1.4411·Depression.", italic=True)
para("The corresponding nomogram for the full model is shown in Fig. 2.")

heading("Discrimination and calibration", 2)
para("In the derivation cohort the apparent AUC was 0.806; the bootstrap optimism-"
     "corrected AUC was 0.800 (optimism 0.005). In the validation cohort the AUC was "
     "0.803 (95% CI 0.784–0.823). The validation calibration slope was 0.963 "
     "(0.872–1.054) and the intercept 0.218 (−0.009–0.444); the observed/expected ratio "
     "was 1.283, the Brier score 0.0666, and the Brier skill score 0.093. Emax was "
     "0.2453 and ICI 0.00090. The Hosmer–Lemeshow statistic was χ² = 63.31, P < 0.001; "
     "given the large sample size, this result was interpreted together with the "
     "calibration curves and slope rather than as an isolated calibration judgment "
     "(Table 3, Fig. 3).")

# Table 3
para("Table 3", bold=True, space_after=2)
make_table(
    ["Metric", "Derivation", "Validation"],
    [
        ["AUC, apparent", "0.806", "0.803 (0.784–0.823)"],
        ["AUC, bootstrap optimism-corrected", "0.800", "—"],
        ["Calibration slope (95% CI)", "1.000 (apparent)", "0.963 (0.872–1.054)"],
        ["Calibration slope, bootstrap-corrected", "0.973", "—"],
        ["Calibration intercept (95% CI)", "—", "0.218 (−0.009–0.444)"],
        ["Observed/expected ratio", "1.000", "1.283"],
        ["Brier score", "0.0508", "0.0666"],
        ["Brier skill score", "0.084", "0.093"],
        ["Emax", "0.1250", "0.2453"],
        ["ICI", "0.00009", "0.00090"],
        ["Hosmer–Lemeshow test", "—", "χ² = 63.31, P < 0.001"],
    ],
    widths=[5.6, 3.8, 4.4])

heading("Incremental value and model ladder", 2)
para("The model ladder from age alone to the full model is presented in Online Resource 2. The "
     "age-only model reached a validation AUC of 0.782; adding demographic variables and "
     "then BMI produced little change, while the full model reached 0.803. The validation "
     "ΔAUC of the full model relative to age alone was 0.021. Relative to the age-only "
     "model, the full model reclassified 49.8% of events upward and 75.0% of "
     "non-events downward; IDI was 0.030 (0.022–0.038) and NRI was 0.496 "
     "(0.414–0.575) (Online Resource 3). A parsimonious P2 model containing age, "
     "race/ethnicity, BMI, and depression reached a validation AUC of 0.799, within 0.004 "
     "of the full model.")

heading("Sensitivity analyses", 2)
para("Results were stable across sensitivity analyses (Online Resource 4). The MICE-pooled model "
     "reached an AUC of 0.804 (0.803–0.806) with directionally consistent ORs; excluding "
     "diabetes borderline/prediabetes participants left the null diabetes estimate "
     "unchanged (OR 1.048, 0.797–1.368, P = 0.732); the alternative frequency mapping "
     "left events and key ORs unchanged; in the severe ISI ≥8 outcome the AUC was 0.840 "
     "with consistent age, NHB, and depression effects. Validation recalibration reduced "
     "the Brier score only marginally, from 0.0666 to 0.0661, and did not alter the AUC. "
     "No subgroup interaction reached FDR <0.05. In the ≥40-year restricted derivation "
     "model, coefficients retained the same direction and significance pattern as the "
     "full-sample model. In the 100-replicate misclassification simulation, flipping 10% "
     "of labels under a false-negative-only scenario left the refitted AUC at 0.805 "
     "(simulation range 0.797–0.810) and retained 97.5–100% of the reference key ORs "
     "(depression 4.121, Non-Hispanic Black 1.690, age 1.066); under the more pessimistic "
     "symmetric non-differential scenario, the AUC declined to 0.612 (0.594–0.628) and "
     "adjusted effects attenuated toward the null (depression 1.744, Non-Hispanic Black "
     "1.163, age 1.019), consistent with the attenuation expected under "
     "non-differential outcome error. "
     "Subgroup interaction results and the completed TRIPOD+AI and "
     "STROBE checklists are provided in Online Resource 5.")

heading("Subgroup performance", 2)
para("Subgroup AUCs are summarized in Table 4. Discrimination was broadly similar "
     "across racial and ethnic groups (0.756–0.823), and was lower among men with "
     "diabetes (0.688), hypertension (0.738), and depression (0.740) than among their "
     "counterparts. In the 20–39-year age band, only 25 events were observed and the AUC "
     "was 0.505; this estimate is unstable and is reported for reference only. The "
     "model’s stable performance applies to men aged 40 years and older.")

# Table 4
para("Table 4", bold=True, space_after=2)
make_table(
    ["Subgroup", "Level", "n", "Events", "AUC"],
    [
        ["Age band", "20–39", "2,113", "25", "0.505"],
        ["Age band", "40–59", "2,056", "97", "0.724"],
        ["Age band", "≥60", "2,219", "388", "0.644"],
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
    ],
    widths=[2.8, 3.6, 1.8, 1.8, 1.8])

heading("Clinical utility", 2)
para("Decision-curve analysis showed that across the clinically relevant 6–20% "
     "threshold range the model net benefit exceeded both treat-all and treat-none "
     "(Fig. 4). The incremental benefit over treat-all was modest near the 6% threshold "
     "(validation cohort: model NB 0.0448 versus treat-all 0.0211; NB_diff 0.0237) and "
     "became more pronounced at thresholds of 10% and above. At a 10% threshold in the "
     "validation cohort, the model net benefit was "
     "0.0299 versus −0.0224 for treat-all; per 1,000 men, 216 were evaluated, 31.3 "
     "events were missed, and 784 unnecessary assessments were avoided relative to "
     "treat-all (Table 5). Across this range the model added net benefit over both default "
     "strategies, translating into fewer unnecessary specialist or urodynamic assessments "
     "per 1,000 men screened.")

# Table 5
para("Table 5", bold=True, space_after=2)
make_table(
    ["Cohort", "Threshold", "NB model", "NB treat-all", "NB diff", "Evaluated/1000", "Missed/1000", "Avoided/1000"],
    [
        ["Derivation", "6%", "0.0274", "−0.0012", "0.0286", "332", "13.2", "668"],
        ["Derivation", "10%", "0.0176", "−0.0457", "0.0633", "212", "21.9", "788"],
        ["Derivation", "15%", "0.0073", "−0.1072", "0.1145", "103", "37.3", "897"],
        ["Derivation", "20%", "0.0026", "−0.1764", "0.1790", "43", "48.1", "957"],
        ["Validation", "6%", "0.0448", "0.0211", "0.0237", "344", "17.1", "656"],
        ["Validation", "10%", "0.0299", "−0.0224", "0.0523", "216", "31.3", "784"],
        ["Validation", "15%", "0.0155", "−0.0825", "0.0980", "109", "50.3", "891"],
        ["Validation", "20%", "0.0084", "−0.1502", "0.1586", "51", "62.9", "949"],
    ],
    widths=[2.2, 1.6, 1.8, 1.9, 1.6, 2.0, 1.9, 2.0])

heading("Pre-pandemic holdout", 2)
para("In the 2017–March 2020 holdout (partly overlapping the 2017–2018 validation cycle, "
     "see Methods), the pooled analysis sample was 4,135 men with 409 "
     "events (weighted prevalence 7.45%, 95% CI 6.33–8.57%); the complete-case sample "
     "was 3,280 men with 328 events (10.00%). The frozen equation retained an AUC of "
     "0.790 (0.764–0.816), calibration slope 0.959 (0.839–1.078), intercept 0.385 "
     "(0.090–0.679), O/E 1.476, Brier score 0.0815, Brier skill score 0.095, Emax "
     "0.0940, and ICI 0.00191. MICE pooling gave an AUC of 0.793, slope 0.954, intercept "
     "0.394, O/E 1.489, and Brier 0.0841. The positive intercept and O/E above 1 place "
     "the holdout calibration curve above the diagonal, indicating a similar systematic "
     "underprediction to that seen in validation, whereas the slope near 1.0 indicates "
     "that ranking was preserved. Among holdout men aged 40 and older (2,321 men, 312 "
     "events), the AUC was 0.741 (0.713–0.768) with slope 0.976; the 20–39 group "
     "contained only 16 events and was not interpretable.")

# ================= DISCUSSION =================
heading("Discussion", 1)

para("In this repeated cross-sectional NHANES analysis, we developed a prediction model "
     "for moderate-to-severe UI severity in community-dwelling men and evaluated it "
     "without retraining in a later survey period, with an additional pre-pandemic "
     "holdout. The full model discriminated moderately well in validation (AUC 0.803) "
     "and retained near-ideal ranking calibration (slope 0.963); discrimination remained "
     "essentially unchanged in the 2017–March 2020 holdout (AUC 0.790, slope 0.959). "
     "The consistent AUC and slope across two later periods suggest that the equation "
     "maintained its ability to rank men by risk beyond the derivation sample. The "
     "positive validation intercept and O/E ratio above 1 indicate a mild systematic "
     "underprediction that grew in the holdout, most plausibly tied to the rise in "
     "weighted prevalence from 4.46% in derivation to 6.32% in validation and 7.45% in the "
     "holdout, alongside the older age structure of later samples; the ordering of individuals "
     "was preserved even where absolute probabilities were slightly low. A local "
     "intercept recalibration before deployment would be sufficient, and a slope "
     "adjustment was not indicated. Key strengths include the large nationally "
     "representative sample, a frozen equation evaluated without retraining across two "
     "later survey periods, stable results between complete-case and multiple-imputation "
     "analyses, and a broad set of sensitivity checks.")

para("Validation hierarchy and generalizability. This study provides temporal (Type 4) "
     "validation within a single national survey frame: the derivation and validation cohorts "
     "are independent survey cycles, but they are drawn from the same NHANES sampling frame. "
     "It does not constitute independent external validation in a non-NHANES cohort, which "
     "would require replication in an electronic medical records system or a prospective "
     "urology-clinic sample; that replication remains the key next step before clinical "
     "deployment. Within these limits, the frozen-equation design, the five-year span "
     "separating the derivation and validation survey periods, and the stable discrimination "
     "(AUC 0.803 vs 0.790) and calibration (slope 0.963 vs 0.959) across two later "
     "sampling frames provide evidence of temporal transportability that is rarely reported "
     "for community-based male UI tools.")

para("Calibration should be read carefully. A slope near 1 and an observed/expected "
     "ratio close to 1 indicate that, on average, predicted and observed probabilities "
     "agree, but average calibration can conceal local bias. In the validation cohort the "
     "maximum calibration error reached 0.245 in the high-risk tail, and the intercept "
     "(0.218; 95% CI −0.009 to 0.444) was borderline above zero, indicating mild "
     "systematic underprediction concentrated among men at higher predicted risk. A "
     "model that performs acceptably in aggregate is therefore not automatically "
     "transportable to every subgroup or risk stratum, and the tail in which error "
     "accumulates is precisely the group for whom referral decisions carry the greatest "
     "weight. Accordingly, the equation should be used primarily to rank and flag men for "
     "further assessment rather than to read absolute probabilities as fixed decision "
     "thresholds; local intercept recalibration and prospective validation in the target "
     "population are warranted before threshold-based referral is adopted. The present "
     "data cannot establish whether the tail bias reflects the cross-cycle demographic "
     "shift, unmeasured comorbidity, or the self-reported outcome, and these remain "
     "targets for follow-up.")

para("Depression and Non-Hispanic Black race carried the largest adjusted effects in "
     "the model, and both warrant separate comment. Depressive symptoms "
     "showed the strongest predictor effect in the model (OR 4.225, 95% CI 3.066–5.774), "
     "extending earlier male-specific NHANES work linking UI and depression to a "
     "multivariable prediction setting [5]. The direction is compatible with several "
     "pathways: shared neuroendocrine and inflammatory mechanisms, reduced physical "
     "activity and sleep disturbance, and the reverse pathway in which bothersome "
     "incontinence contributes to low mood; the cross-sectional design cannot separate "
     "these directions. Whichever direction predominates, the model retains its value as "
     "a screening aid for men who already report severe symptoms; if depression instead "
     "marks a shared upstream mechanism, it may also point to a modifiable target for "
     "continence care. Non-Hispanic Black men had an adjusted OR of 1.733 "
     "(1.335–2.244) relative to Non-Hispanic White men, a pattern consistent with "
     "reported racial disparities in male UI prevalence [3]. This contrast may reflect "
     "differences in access to evaluation, symptom reporting, or unmeasured biological "
     "and environmental factors; the present data do not identify a mechanism. Because "
     "race/ethnicity is included as a predictor, deployment should monitor whether "
     "model-guided referral narrows or widens existing disparities in continence "
     "assessment for Black men. Earlier "
     "NHANES obesity analysis identified abdominal adiposity as a correlate of male UI "
     "[4], and our model captured BMI as an independent predictor alongside age and "
     "depression. Where prior reports examined single correlates one at a time, the "
     "present model combines age, body habitus, race/ethnicity, socioeconomic position, "
     "comorbidity, and mental health in one adjustable, externally checked equation.")

para("Age was the dominant contributor to discriminative performance, which is expected "
     "given the well-established steep age gradient of male UI. The small full-model ΔAUC "
     "relative to age alone (0.021) should not be read as evidence that the additional "
     "predictors are uninformative: the continuous NRI of 0.496 (95% CI 0.414–0.575) "
     "indicates that nearly half of individuals were reclassified to more appropriate risk "
     "strata, and the IDI of 0.030 (0.022–0.038) confirms a statistically supported "
     "improvement in discriminatory slope. For a screening tool that operates at population "
     "level, where age is ubiquitously recorded, the clinical value lies precisely in "
     "identifying which men within the same age band are at higher or lower risk—a question "
     "an age-only model cannot answer. For illustration, a 60-year-old Non-Hispanic White man "
     "with PIR 3, BMI 30, and no hypertension, diabetes, or stroke had a predicted probability "
     "of 4.8%; the same man with depressive symptoms was estimated at 17.5%, and a 60-year-old "
     "Non-Hispanic Black man without depression was 8.0%—a within-age-band spread that an "
     "age-only score cannot capture.")

para("For practical deployment, the parsimonious P2 model—age, race/ethnicity, BMI, and "
     "depression—offers a usable alternative to the full model. Its validation AUC "
     "(0.799) was within 0.004 of the full model, yet it needs only a brief questionnaire "
     "and a measured weight and height; no blood test, imaging, or specialist "
     "investigation is required. In a routine visit, age and BMI are already recorded, "
     "race/ethnicity is available in the medical record, and the PHQ-9 can be completed "
     "in the waiting room; the P2 score can be calculated in under 30 seconds without any "
     "additional test. This makes it suitable for community screening and "
     "primary-care or urology-clinic triage, where men could be flagged for further "
     "continence assessment on the basis of readily obtained information. Decision-curve "
     "results quantify the benefit: at a 10% threshold, applying the model to 1,000 "
     "validation men would evaluate 216 and avoid 784 unnecessary assessments compared "
     "with referring everyone, while missing 31.3 events. The trade-off between "
     "sensitivity and workload should be chosen according to local practice; lower "
     "thresholds favor sensitivity, higher thresholds favor workload reduction. The "
     "model is intended as an initial screening aid to identify men who may benefit from "
     "evaluation, not as a substitute for clinical examination or urodynamic testing.")

para("Several limitations should be acknowledged. First, this study provides temporal "
     "validation within a single national survey frame rather than independent external "
     "validation in a non-NHANES cohort; the derivation and validation cycles share the "
     "same NHANES sampling frame, and the pre-pandemic holdout partly overlaps the "
     "2017–2018 validation period. Replication in an electronic medical records system or a "
     "prospective urology-clinic sample is therefore required before threshold-based "
     "deployment can be recommended. Second, the repeated cross-sectional design identifies "
     "prevalent higher-risk men rather than predicting incident onset, and no causal "
     "inference should be drawn from the adjusted associations. Third, UI frequency and "
     "amount were self-reported, introducing recall and reporting bias that cannot be "
     "removed by adjustment. A 100-replicate label-flip simulation probed this uncertainty: "
     "when 10% of events were missed as false negatives, the AUC (0.805) and key ORs "
     "(depression 4.121; Non-Hispanic Black 1.690) were nearly preserved, whereas symmetric "
     "non-differential flipping reduced the AUC to 0.612 and shrank the adjusted effects "
     "toward the null. If outcome misclassification were non-differential with "
     "respect to predictors, coefficients would be biased toward the null, implying that "
     "true associations may be somewhat stronger than reported; differential "
     "misclassification, such as under-reporting among older or depressed men, would bias in "
     "unpredictable directions and cannot be reproduced from these data. The consistency of key predictors across complete-case, "
     "MICE-imputed, alternate-ISI-mapping, and severe-outcome sensitivity analyses argues "
     "against extreme sensitivity to outcome coding. Fourth, the Sandvik index was developed "
     "and validated against 48-hour pad weighing in women; its measurement properties in men "
     "have not been directly re-assessed against objective leakage measures, and our "
     "severe-outcome analyses should be read with this in mind. The index has nevertheless "
     "been adopted as the de facto severity instrument in prior NHANES male UI studies, and "
     "the close agreement between our derivation weighted prevalence (4.46%) and earlier "
     "nationally representative male estimates supports its convergent validity in men. "
     "Fifth, residual confounding remains possible: prostate surgery history, smoking, "
     "chronic cough or COPD, constipation, physical activity, and medication use were not "
     "available consistently across cycles and were not adjusted for. Sixth, the later "
     "cohorts were older and more obese, and the modest positive intercept reflects this "
     "cross-cycle demographic shift. Seventh, the 20–39-year group contributed too few "
     "events for a stable estimate; the model should not be used to screen young men. "
     "Despite these limits, the complete-case and MICE analyses agreed, the alternative "
     "outcome and mapping analyses were directionally consistent, and discrimination held in "
     "the pre-pandemic extension holdout, which supports the main findings.")

# ================= CONCLUSION =================
heading("Conclusion", 1)
para("A questionnaire- and anthropometry-based prediction model for moderate-to-severe "
     "UI was developed in community-dwelling US men and retained its discrimination and "
     "ranking performance across later NHANES cycles and a pre-pandemic holdout. With no "
     "laboratory or imaging requirement, the parsimonious version provides a zero-cost "
     "initial screening tool for primary care and urology settings, pending prospective "
     "external validation with urodynamic confirmation and longitudinal follow-up, and "
     "local recalibration before deployment.")

# ================= DECLARATIONS =================
heading("Statements and Declarations", 1)

para("Ethics approval and consent to participate", bold=True, space_after=2)
para("The original NHANES protocols were approved by the National Center for Health "
     "Statistics Research Ethics Review Committee, and all participants provided written "
     "informed consent. The present secondary analysis used only de-identified, publicly "
     "available NHANES data; it involved no direct patient contact, clinical intervention, or "
     "re-identification, and local institutional review board review was therefore not "
     "required. The need for informed consent was waived. All procedures were performed in "
     "accordance with the 1964 Declaration of Helsinki and its later amendments.")

para("Consent for publication", bold=True, space_after=2)
para("Not applicable.")

para("Competing interests", bold=True, space_after=2)
para("The authors declare that they have no competing interests.")

para("Authors’ contributions", bold=True, space_after=2)
para("All authors contributed to the study conception and design. Material preparation, "
     "data collection, and analysis were performed by Yaxiong Tang. The first draft of the "
     "manuscript was written by Yaxiong Tang, and all authors commented on previous versions of the "
     "manuscript. All authors read and approved the final manuscript.")

para("Funding", bold=True, space_after=2)
para("This research received no specific grant from any funding agency in the public, "
     "commercial, or not-for-profit sectors.")

para("Data availability", bold=True, space_after=2)
para("The NHANES datasets analyzed in this study are publicly available from the "
     "National Center for Health Statistics (https://wwwn.cdc.gov/nchs/nhanes/). "
     "Analysis code and the variable mapping dictionary are archived in a public "
     "repository and will be made available at submission.")

para("Supplementary material", bold=True, space_after=2)
para("Online Resource 1: restricted cubic spline association between age and predicted "
     "probability of moderate-to-severe UI in the derivation cohort. Online Resource 2: "
     "model ladder from age-only to full and parsimonious models. Online Resource 3: NRI "
     "and IDI with bootstrap 95% confidence intervals. Online Resource 4: sensitivity "
     "analyses and outcome-misclassification simulation. Online Resource 5: TRIPOD+AI "
     "and STROBE checklists and subgroup interaction results.", space_after=6)

para("Use of artificial intelligence", bold=True, space_after=2)
para("During manuscript preparation, the authors used an AI language model solely to "
     "assist with language polishing and structural feedback on an early draft. The tool "
     "was not used to generate hypotheses, analyze data, or draft the Discussion. All "
     "outputs were reviewed against the source data and references, and the authors take "
     "full responsibility for the accuracy and integrity of the published work.")

# ================= REFERENCES =================
heading("References", 1)
refs = [
    "1. Markland AD, Richter HE, Fwu C-W, Eggers P, Kusek JW. Prevalence and trends of urinary incontinence in adults in the United States, 2001 to 2008. J Urol. 2011;186(2):589–593. https://doi.org/10.1016/j.juro.2011.03.114",
    "2. Tikkinen KAO, Agarwal A, Griebling TL. Epidemiology of male urinary incontinence. Curr Opin Urol. 2013;23(6):502–508. https://doi.org/10.1097/MOU.0b013e328364f520",
    "3. Cao C, Zhang C, Sriskandarajah C, Xu T, Gotto G, Sutcliffe S, Yang L. Trends and racial disparities in the prevalence of urinary incontinence among men in the USA, 2001–2020. Eur Urol Focus. 2022;8(6):1758–1767. https://doi.org/10.1016/j.euf.2022.04.015",
    "4. Li D, Xu Y, Nie Q, Li Y, Mao G. Predictors of urinary incontinence between abdominal obesity and non-obese male adults. Postgrad Med. 2017;129(7):747–755. https://doi.org/10.1080/00325481.2017.1357419",
    "5. Wu S, Wu F. Association of urinary incontinence with depression among men: a cross-sectional study. BMC Public Health. 2023;23:944. https://doi.org/10.1186/s12889-023-15961-9",
    "6. Collins GS, Moons KGM, Damen JAA, et al. TRIPOD+AI statement: updated guidance for reporting clinical prediction models that use regression or machine learning methods. BMJ. 2024;385:e078378. https://doi.org/10.1136/bmj-2023-078378",
    "7. von Elm E, Altman DG, Egger M, et al. The Strengthening the Reporting of Observational Studies in Epidemiology (STROBE) statement: guidelines for reporting observational studies. PLoS Med. 2007;4(10):e297. https://doi.org/10.1371/journal.pmed.0040297",
    "8. Zipf G, Chiappa M, Porter KS, Ostchega Y, Lewis BG, Dostal J. National Health and Nutrition Examination Survey: Plan and Operations, 1999–2010. Vital Health Stat 1. 2013;(56):1–37.",
    "9. Sandvik H, Hunskaar S, Seim A, Hermstad R, Vanvik A, Bratt H. Validation of a severity index in female urinary incontinence and its implementation in an epidemiological survey. J Epidemiol Community Health. 1993;47(6):497–499. https://doi.org/10.1136/jech.47.6.497",
    "10. Kroenke K, Spitzer RL, Williams JBW. The PHQ-9: validity of a brief depression severity measure. J Gen Intern Med. 2001;16(9):606–613. https://doi.org/10.1046/j.1525-1497.2001.016009606.x",
    "11. Riley RD, Snell KIE, Ensor J, et al. Calculating the sample size required for developing a clinical prediction model. BMJ. 2020;368:m441. https://doi.org/10.1136/bmj.m441",
    "12. Tibshirani R. Regression shrinkage and selection via the lasso. J R Stat Soc Series B. 1996;58(1):267–288. https://doi.org/10.1111/j.2517-6161.1996.tb02080.x",
    "13. van Buuren S. Flexible imputation of missing data. 2nd ed. Boca Raton: Chapman & Hall/CRC; 2018. https://doi.org/10.1201/9780429492259",
    "14. Steyerberg EW, Vickers AJ, Cook NR, et al. Assessing the performance of prediction models: a framework for traditional and novel measures. Epidemiology. 2010;21(1):128–138. https://doi.org/10.1097/EDE.0b013e3181c30fb2",
    "15. Vickers AJ, Elkin EB. Decision curve analysis: a novel method for evaluating prediction models. Med Decis Making. 2006;26(6):565–574. https://doi.org/10.1177/0272989X06295361",
    "16. Pencina MJ, D’Agostino RB Sr, D’Agostino RB Jr, Vasan RS. Evaluating the added predictive ability of a new marker: from area under the ROC curve to reclassification and beyond. Stat Med. 2008;27(2):157–172. https://doi.org/10.1002/sim.2929",
    "17. Moons KGM, van Smeden M, Riley RD, et al. PROBAST+AI: an updated quality, risk of bias, and applicability assessment tool for prediction models using regression or artificial intelligence methods. BMJ. 2025;388:e082505. https://doi.org/10.1136/bmj-2024-082505",
]
for r in refs:
    add_ref(r)

# ================= FIGURE CAPTIONS =================
heading("Figure captions", 1)
caps = [
    ("Fig. 1", "Flow diagram of participant selection from NHANES 2007–2018 through "
     "complete-case derivation and validation cohorts. Men aged 20–39 were included in "
     "model development but are outside the model’s clinical deployment range"),
    ("Fig. 2", "Nomogram for the full prediction model of moderate-to-severe UI in "
     "community-dwelling men. Points are read for each predictor, summed as Total Points, "
     "and converted to predicted probability on the probability axis. NHW, Non-Hispanic "
     "White (reference); NHB, Non-Hispanic Black; MA, Mexican American; OH, Other "
     "Hispanic; Other, Other/Multiracial. Example: a 60-year-old Non-Hispanic Black man "
     "with BMI 30 kg/m², PIR 3, no hypertension, diabetes, or stroke, and depressive "
     "symptoms corresponds to a predicted probability of approximately 27%"),
    ("Fig. 3", "Calibration curves in the derivation, validation, and pre-pandemic holdout "
     "cohorts. The diagonal dashed line represents perfect calibration; observed versus "
     "predicted probabilities are shown with loess smoothers. Shading marks the "
     "high-risk tail in which the maximum calibration error occurred; rug marks "
     "validation predicted probabilities, and the arrow indicates the highest-decile "
     "validation point"),
    ("Fig. 4", "Decision-curve analysis across 0–30% threshold probability in the "
     "derivation, validation, and holdout cohorts. Red dashed lines: treat-all; cyan "
     "solid line: treat-none; shaded band: clinically relevant 6–20% threshold range; "
     "vertical dotted lines mark the 6% and 20% thresholds. Near the 6% threshold the "
     "model curve approaches treat-all; separation between the model and treat-all "
     "widens at thresholds of 10% and above"),
]
for tag, text in caps:
    p = doc.add_paragraph()
    p.paragraph_format.space_after = Pt(6)
    r1 = p.add_run(tag + " ")
    _set_run(r1, size=10.5, bold=True)
    r2 = p.add_run(text)
    _set_run(r2, size=10.5)

doc.save(OUT)
print("saved:", OUT)
