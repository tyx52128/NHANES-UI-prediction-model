# 05_module5_table1.R —— 模块5: 加权基线 Table 1(手工加权汇总, 稿件口径)
library(dplyr); library(survey)

proj <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
outdir <- file.path(proj, "output")
dat <- readRDS(file.path(outdir, "merged_deriv_val.rds"))

# ---- 5.1 标签与补充变量 ----
dat$race <- factor(dat$RIDRETH1, levels = 1:5,
  labels = c("Mexican American", "Other Hispanic", "Non-Hispanic White",
             "Non-Hispanic Black", "Other/Multiracial"))
dat$KIQ480[dat$KIQ480 %in% c(7, 9)] <- NA
bin_lab <- function(x) factor(x, levels = c(0, 1), labels = c("No", "Yes"))
dat$hypertension    <- bin_lab(dat$hypertension)
dat$diabetes        <- bin_lab(dat$diabetes)
dat$stroke          <- bin_lab(dat$stroke)
dat$depression_phq9 <- bin_lab(dat$depression_phq9)
dat$wt <- dat$WTMEC2YR / 3

des <- svydesign(ids = ~SDMVPSU, strata = ~SDMVSTRA, nest = TRUE,
                 weights = ~wt, data = dat)

cont_vars <- c("RIDAGEYR", "INDFMPIR", "BMXBMI", "KIQ480")
cat_vars  <- c("race", "hypertension", "diabetes", "stroke", "depression_phq9")
cont_lab  <- c("Age (years)", "PIR", "BMI (kg/m²)", "Nocturia (times/night)")
cat_lab   <- c("Race/Ethnicity", "Hypertension", "Diabetes", "Stroke", "Depression (PHQ-9≥10)")

# ---- 加权汇总辅助 ----
wmean <- function(d, x) { ok <- !is.na(d[[x]]); sum(d$wt[ok]*d[[x]][ok])/sum(d$wt[ok]) }
wsd   <- function(d, x) { ok <- !is.na(d[[x]]); m <- wmean(d, x)
  sqrt(sum(d$wt[ok]*(d[[x]][ok]-m)^2)/sum(d$wt[ok])) }
wquant <- function(x, w, q) { ok <- !is.na(x) & !is.na(w); o <- order(x[ok])
  xx <- x[ok][o]; ww <- w[ok][o]; cw <- cumsum(ww)/sum(ww); xx[which(cw >= q)[1]] }
wprop <- function(d, x, lvl) { ok <- !is.na(d[[x]]);
  sum(d$wt[ok]*(d[[x]][ok]==lvl))/sum(d$wt[ok]) }

# 分布判定(脚本06): 年龄近对称用均值(SD); PIR/BMI/夜尿右偏用中位数(IQR)
med_vars <- c("INDFMPIR", "BMXBMI", "KIQ480")

# 未调整 p 值: 连续 svyglm 线性 Wald; 二分类 svyglm 二项 Wald; 种族 svy 卡方
p_cont <- function(des, y, g) {
  m <- svyglm(as.formula(paste(y, "~", g)), design = des)
  coef(summary(m))[2, 4] }
p_bin  <- function(des, y, g) {
  m <- svyglm(as.formula(paste0("I(", y, "==\"Yes\") ~ ", g)), design = des,
              family = binomial())
  coef(summary(m))[2, 4] }
p_race <- function(des, g) { svychisq(as.formula(paste("~ race +", g)), design = des)$p.value }

# ---- 5.2 主表: 推导 vs 验证 ----
build_table <- function(dsub, group_col, groups, labels = NULL) {
  rows <- list()
  des_sub <- subset(des, get(group_col) %in% groups)
  # 连续变量
  for (i in seq_along(cont_vars)) {
    x <- cont_vars[i]
    vals <- sapply(groups, function(g) {
      dd <- dsub[dsub[[group_col]] == g, ]
      if (x %in% med_vars) {
        sprintf("%.1f (%.1f–%.1f)", wquant(dd[[x]], dd$wt, .5),
                wquant(dd[[x]], dd$wt, .25), wquant(dd[[x]], dd$wt, .75))
      } else {
        sprintf("%.1f (%.1f)", wmean(dd, x), wsd(dd, x))
      } })
    pv <- p_cont(des_sub, x, group_col)
    rows[[length(rows)+1]] <- data.frame(
      Variable = cont_lab[i], Level = "", t(vals), p = pv, stringsAsFactors = FALSE)
  }
  # 分类变量
  for (j in seq_along(cat_vars)) {
    x <- cat_vars[j]; lv <- levels(dsub[[x]])
    if (x == "race") { pv <- p_race(des_sub, group_col) } else { pv <- p_bin(des_sub, x, group_col) }
    for (lvl in lv) {
      vals <- sapply(groups, function(g) {
        dd <- dsub[dsub[[group_col]] == g, ]
        sprintf("%.1f%%", 100*wprop(dd, x, lvl)) })
      rows[[length(rows)+1]] <- data.frame(
        Variable = if (lvl == lv[1]) cat_lab[j] else "", Level = lvl,
        t(vals), p = if (lvl == lv[1]) pv else NA, stringsAsFactors = FALSE)
    }
  }
  out <- do.call(rbind, rows)
  colnames(out)[3:(2+length(groups))] <- groups
  out
}

main_tab <- build_table(dat, "cohort", c("derivation", "validation"))
colnames(main_tab)[3:4] <- c("Derivation 2007-2012", "Validation 2013-2018")
n_main <- dat %>% group_by(cohort) %>% summarise(n = n(), ev = sum(ui_modsev == 1, na.rm = TRUE))
n_main_row <- data.frame(Variable = "n (unweighted; events)", Level = "",
  g1 = sprintf("%d (%d)", n_main$n[1], n_main$ev[1]),
  g2 = sprintf("%d (%d)", n_main$n[2], n_main$ev[2]),
  p = NA_character_, stringsAsFactors = FALSE)
names(n_main_row) <- names(main_tab)
main_tab <- rbind(n_main_row, main_tab)
write.csv(main_tab, file.path(outdir, "table1_deriv_vs_val.csv"), row.names = FALSE)

# ---- 5.3 补充表: 推导队列按结局分层 ----
dat_d <- dat %>% filter(cohort == "derivation")
sec_tab <- build_table(dat_d, "ui_modsev", c("0", "1"))
colnames(sec_tab)[3:4] <- c("UI non-severe", "Moderate-severe UI")
n_sec <- dat_d %>% group_by(ui_modsev) %>% summarise(n = n())
n_sec_row <- data.frame(Variable = "n (unweighted)", Level = "",
  g1 = n_sec$n[1], g2 = n_sec$n[2],
  p = NA_character_, stringsAsFactors = FALSE)
names(n_sec_row) <- names(sec_tab)
sec_tab <- rbind(n_sec_row, sec_tab)
write.csv(sec_tab, file.path(outdir, "table1_deriv_by_outcome.csv"), row.names = FALSE)

# ---- 5.4 缺失计数 ----
miss_tab <- dat %>% group_by(cohort) %>% summarise(
  n = n(), age_miss = sum(is.na(RIDAGEYR)), race_miss = sum(is.na(race)),
  pir_miss = sum(is.na(INDFMPIR)), bmi_miss = sum(is.na(BMXBMI)),
  hyp_miss = sum(is.na(hypertension)), dia_miss = sum(is.na(diabetes)),
  str_miss = sum(is.na(stroke)), dep_miss = sum(is.na(depression_phq9)),
  nocturia_miss = sum(is.na(KIQ480)), outcome_miss = sum(is.na(ui_modsev)),
  .groups = "drop")
write.csv(as.data.frame(miss_tab), file.path(outdir, "table1_missing.csv"), row.names = FALSE)

# ---- 5.5 报告 ----
report <- file.path(outdir, "module5_table1_report.txt")
con <- file(report, open = "w", encoding = "UTF-8")
cat("模块5 加权基线 Table 1\n", file = con)
cat("=======================\n\n", file = con)
cat("--- 主表: 推导 vs 验证(年龄均值(SD); PIR/BMI/夜尿中位数(IQR); 分类 n(%); p=未调整 survey Wald/卡方) ---\n", file = con)
writeLines(capture.output(print(main_tab, row.names = FALSE)), con)
cat("\n--- 补充表: 推导队列按中重度 UI 分层 ---\n", file = con)
writeLines(capture.output(print(sec_tab, row.names = FALSE)), con)
cat("\n--- 缺失计数(未加权) ---\n", file = con)
writeLines(capture.output(print(as.data.frame(miss_tab), row.names = FALSE)), con)
cat("\nDIQ010 code 3(临界/前期) 例数: ", sum(dat$DIQ010 == 3, na.rm = TRUE),
    " (主分析归非糖尿病; 敏感性剔除复核)\n", file = con)
close(con)

cat("\n=== 主表 ===\n"); print(main_tab, row.names = FALSE)
cat("\n=== 补充表(推导按结局) ===\n"); print(sec_tab, row.names = FALSE)
cat("\n报告: ", report, "\n")
