# 26_rebuild_tables.R —— 按优化结果重建 Table3 并新增 Table5/6/7
options(stringsAsFactors = FALSE)
proj <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
out <- file.path(proj,"output"); tdir <- file.path(out,"tables")
o <- readRDS(file.path(out,"opt_results.rds"))
m7 <- readRDS(file.path(out,"module7_val.rds"))

# ---- Table3 判别与校准(修订版) ----
t3 <- data.frame(
  Metric=c("AUC apparent","AUC optimism-corrected (B=1000)","Calibration slope (95%CI)",
    "Calibration slope, bootstrap-corrected","Calibration intercept (95%CI)","Observed/Expected (O/E)",
    "Brier score","Brier skill score (vs prevalence)","Emax","ICI",
    "Hosmer-Lemeshow test"),
  Derivation=c("0.806","0.800","1.000 (apparent, by construction)","0.973","—","1.000",
    "0.0508","0.084","0.1250","0.00009","—"),
  Validation=c("0.803 (0.784–0.823)","—","0.963 (0.872–1.054)","—","0.218 (-0.009–0.444)","1.283",
    "0.0666","0.093","0.2453","0.00090","χ²=63.31, p<0.001 (large-sample sensitive; see note)"))
write.csv(t3, file.path(tdir,"Table3_performance.csv"), row.names=FALSE)

# ---- Table5 模型阶梯与增量 ----
lad <- o$ladder
lad$Variables <- c("Age","Age, race, PIR","Age, race, PIR, BMI",
  "Age, race, PIR, BMI, hypertension, diabetes, stroke, depression",
  "Age, BMI, depression","Age, race, BMI, depression")
write.csv(lad, file.path(tdir,"Table5_model_ladder.csv"), row.names=FALSE)

# ---- Table6 亚组表现(验证集) ----
write.csv(o$sub_tbl, file.path(tdir,"Table6_subgroup_performance.csv"), row.names=FALSE)

# ---- Table7 DCA 临床阈值 ----
write.csv(o$dca_tbl, file.path(tdir,"Table7_DCA_thresholds.csv"), row.names=FALSE)

# ---- NRI/IDI 附补充表 ----
write.csv(o$comp, file.path(tdir,"TableS1_NRI_IDI.csv"), row.names=FALSE)

cat("Tables rebuilt.\n")
print(t3)
