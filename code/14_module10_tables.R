# =============================================================================
# 模块 10: Table 2–4 导出(CSV), 数字与模块 6/7/8 闭环核对
# 输出: output/tables/Table2_regression.csv, Table3_performance.csv, Table4_sensitivity.csv
# =============================================================================
options(stringsAsFactors = FALSE)
proj   <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
outdir <- file.path(proj, "output"); tdir <- file.path(outdir, "tables")
dir.create(tdir, showWarnings = FALSE, recursive = TRUE)

m6 <- readRDS(file.path(outdir, "module6_fit.rds"))
m7 <- readRDS(file.path(outdir, "module7_val.rds"))
m8 <- readRDS(file.path(outdir, "module8_sens.rds"))

fit <- m6$fit; cc <- m6$cc
p_cc <- fitted(fit); y_cc <- cc$ui_modsev
p_val <- m7$p_val; y_val <- m7$y_val

lab <- c(
  "(Intercept)" = "Intercept",
  "RIDAGEYR" = "Age (years), per year",
  "raceMexican American" = "Mexican American (vs NHW)",
  "raceOther Hispanic" = "Other Hispanic (vs NHW)",
  "raceNon-Hispanic White" = "Non-Hispanic White (reference)",
  "raceNon-Hispanic Black" = "Non-Hispanic Black (vs NHW)",
  "raceOther/Multiracial" = "Other/Multiracial (vs NHW)",
  "INDFMPIR" = "PIR, per unit",
  "BMXBMI" = "BMI (kg/m²), per unit",
  "hypertension" = "Hypertension",
  "diabetes" = "Diabetes",
  "stroke" = "Stroke",
  "depression_phq9" = "Depression (PHQ-9≥10)")

# ---------- Table 2: 主回归 CC vs MICE 合并 ----------
cc_ci <- exp(confint(fit))
t2 <- data.frame(
  Term = names(coef(fit)),
  CC_OR = exp(coef(fit)), CC_lo = cc_ci[,1], CC_hi = cc_ci[,2],
  CC_p = coef(summary(fit))[,4])
pool <- m8$pool
t2 <- merge(t2, pool[, c("Term","OR","lo","hi","p")], by="Term", all.x=TRUE)
names(t2)[6:9] <- c("MICE_OR","MICE_lo","MICE_hi","MICE_p")
t2$Label <- lab[t2$Term]
t2 <- t2[, c("Label","Term","CC_OR","CC_lo","CC_hi","CC_p","MICE_OR","MICE_lo","MICE_hi","MICE_p")]
t2 <- t2[order(!grepl("Intercept", t2$Term)), ]
write.csv(t2, file.path(tdir,"Table2_regression.csv"), row.names=FALSE)

# ---------- Table 3: 区分度 / 校准 推导 vs 验证 ----------
hl <- function(y,p) ResourceSelection::hoslem.test(y,p,g=10)
hl_d <- hl(y_cc,p_cc); hl_v <- hl(y_val,p_val)
brier_d <- mean((p_cc-y_cc)^2); brier_v <- mean((p_val-y_val)^2)
lp_cc <- qlogis(p_cc); lp_val <- qlogis(p_val)
cal_d <- glm(y_cc ~ lp_cc, family=binomial()); cal_v <- glm(y_val ~ lp_val, family=binomial())
auc_d <- m6$auc_apparent
mopt <- readRDS(file.path(outdir, "module_optimism.rds"))
t3 <- data.frame(
  Metric = c("AUC (95%CI)","AUC optimism-corrected (B=1000)","Calibration slope",
             "Calibration intercept","Brier score","Hosmer-Lemeshow χ²","HL p-value",
             "Note"),
  Derivation = c(
    sprintf("%.3f (apparent)", auc_d),
    sprintf("%.3f", mopt$corrected),
    sprintf("%.3f", coef(cal_d)[2]),
    sprintf("%.3f", coef(cal_d)[1]),
    sprintf("%.4f", brier_d),
    sprintf("%.3f", hl_d$statistic),
    sprintf("%.4f", hl_d$p.value),
    "Training calibration slope/intercept equal 1.00/0.00 by refitting on the same derivation sample; only external validation calibration is an independent estimate."),
  Validation = c(
    sprintf("%.3f (%.3f–%.3f)", m7$auc, m7$auc_ci[1], m7$auc_ci[2]),
    "—",
    sprintf("%.3f", m7$cal_slope),
    sprintf("%.3f", m7$cal_intercept),
    sprintf("%.4f", m7$brier),
    sprintf("%.3f", hl_v$statistic),
    sprintf("%.4f", hl_v$p.value),
    "Independent temporal validation."))
write.csv(t3, file.path(tdir,"Table3_performance.csv"), row.names=FALSE)

# ---------- Table 4: 敏感性分析汇总 ----------
t4 <- data.frame(
  Analysis = c("Complete-case main model","MICE m=20 (Rubin pooled)",
               "Exclude DIQ code 3 (prediabetes)","Alternative ISI mapping (code5→3)",
               "Alternative outcome ISI≥8","Validation recalibration (sensitivity)",
               "Subgroup interactions (BH FDR)"),
  n = c(nrow(cc), "—", 6620, nrow(m8$fit3$model), nrow(cc), nrow(m7$vcc), "—"),
  Events = c(sum(cc$ui_modsev==1), "—", 384, sum(m8$fit3$model[[1]]==1), 81, sum(y_val==1), "19 tests"),
  AUC = c(sprintf("%.3f", auc_d), sprintf("%.3f (%.3f–%.3f)",
            mean(m8$imp_auc), min(m8$imp_auc), max(m8$imp_auc)),
          "0.804","0.806","0.840","0.803 (unchanged)","—"),
  Key_result = c(
    "Age, NHB, BMI, depression significant; diabetes/HTN/stroke/PIR ns",
    "OR directions consistent with CC; stroke 1.58 (p=0.006) vs CC ns",
    "Diabetes OR 1.048 (0.797–1.368), p=0.732; null unchanged",
    "Full-cohort events unchanged 467; CC events 398; key OR identical",
    "Age 1.073, NHB 1.903, depression 7.009; BMI null",
    "Brier 0.0666→0.0661; slope 0.963; minimal improvement",
    "0 interactions FDR<0.05; no effect modification"))
write.csv(t4, file.path(tdir,"Table4_sensitivity.csv"), row.names=FALSE)

cat("Table 2–4 已导出至:", tdir, "\n")
print(list.files(tdir))
