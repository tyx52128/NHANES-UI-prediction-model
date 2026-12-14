# =============================================================================
# 模块 11: 结局错分稳健性模拟(补充材料 OR4 佐证)
# 在推导完整病例上人为制造二分类结局错分, 重拟合最终模型, 量化 AUC 与关键 OR 衰减
# 情景 A: 对称非差异性错分 —— 事件/非事件各以 10% 概率翻转 (敏感度=特异度=0.90)
# 情景 B: 仅假阴性错分 —— 事件以 10% 概率翻为非事件, 非事件不动 (对应自报漏报)
# 每次重复: (1) 用错分结局重拟合 glm, 记录重拟合 AUC;
#           (2) 参考模型冻结线性预测子对错误结局排序, 记录冻结 AUC
# 输出: output/misclassification_replicates.csv
#       output/misclassification_summary.csv
#       output/module11_misclassification_report.txt
# =============================================================================
options(stringsAsFactors = FALSE)
set.seed(20261205)
library(dplyr); library(pROC)

proj   <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
outdir <- file.path(proj, "output")
con <- file(file.path(outdir, "module11_misclassification_report.txt"),
            open = "wt", encoding = "UTF-8")
cat0 <- function(...) { cat(...); cat(..., file = con, append = TRUE) }

dat <- readRDS(file.path(outdir, "merged_deriv_val.rds"))
dat$race <- factor(dat$RIDRETH1, levels = 1:5,
  labels = c("Mexican American", "Other Hispanic", "Non-Hispanic White",
             "Non-Hispanic Black", "Other/Multiracial"))
dat$race <- relevel(dat$race, ref = "Non-Hispanic White")
deriv <- dat %>% filter(cohort == "derivation")

model_vars <- c("RIDAGEYR", "race", "INDFMPIR", "BMXBMI",
                "hypertension", "diabetes", "stroke", "depression_phq9")
fmla <- as.formula(paste("ui_modsev ~", paste(model_vars, collapse = " + ")))

cc <- deriv[complete.cases(deriv[, c(model_vars, "ui_modsev")]), ]
y  <- cc$ui_modsev
cat0(sprintf("推导完整病例 n=%d, 事件=%d (事件率 %.2f%%)\n\n",
             nrow(cc), sum(y == 1), 100 * mean(y)))

# ---- 参考模型(真实结局) ----
fit_ref <- glm(fmla, data = cc, family = binomial())
lp_ref  <- as.numeric(predict(fit_ref, type = "link"))
auc_ref <- as.numeric(auc(roc(y, fitted(fit_ref), quiet = TRUE)))
ref_or  <- exp(coef(fit_ref))
cat0(sprintf("参考模型表观 AUC = %.3f\n", auc_ref))
cat0("参考模型 OR:\n")
ref_tab <- data.frame(Term = names(ref_or), OR = round(ref_or, 3))
cat0(paste(capture.output(print(ref_tab, row.names = FALSE)), collapse = "\n"), "\n\n")

key_terms <- c("RIDAGEYR", "raceNon-Hispanic Black", "BMXBMI",
               "hypertension", "stroke", "depression_phq9")

flip_symmetric <- function(y, p) {
  y_star <- y
  ev <- which(y == 1); nev <- which(y == 0)
  y_star[ev]  <- ifelse(runif(length(ev))  < p, 0L, 1L)
  y_star[nev] <- ifelse(runif(length(nev)) < p, 1L, 0L)
  y_star
}

flip_false_negative <- function(y, p) {
  y_star <- y
  ev <- which(y == 1)
  y_star[ev] <- ifelse(runif(length(ev)) < p, 0L, 1L)
  y_star
}

B <- 100L
scenarios <- list(A_symmetric = flip_symmetric, B_false_negative = flip_false_negative)
p <- 0.10

rep_rows <- list()
for (sc in names(scenarios)) {
  flipper <- scenarios[[sc]]
  for (b in seq_len(B)) {
    y_star <- flipper(y, p)
    cc_s <- cc; cc_s$ui_modsev <- y_star
    fit_s <- glm(fmla, data = cc_s, family = binomial())
    auc_refit  <- as.numeric(auc(roc(y_star, fitted(fit_s), quiet = TRUE)))
    auc_frozen <- as.numeric(auc(roc(y_star, plogis(lp_ref), quiet = TRUE)))
    row <- data.frame(scenario = sc, replicate = b,
                      event_rate = mean(y_star),
                      auc_refit = auc_refit, auc_frozen = auc_frozen)
    ors <- exp(coef(fit_s))
    for (kt in key_terms) row[[paste0("OR_", kt)]] <- ors[kt]
    rep_rows[[length(rep_rows) + 1]] <- row
  }
}
rep_df <- do.call(rbind, rep_rows)
write.csv(rep_df, file.path(outdir, "misclassification_replicates.csv"),
          row.names = FALSE)

# ---- 汇总: 中位数与 2.5/97.5 百分位 ----
summ_rows <- list()
for (sc in names(scenarios)) {
  s <- rep_df[rep_df$scenario == sc, ]
  summ_rows[[length(summ_rows) + 1]] <- data.frame(
    scenario = sc, metric = "AUC_refit", ref = round(auc_ref, 3),
    median = round(median(s$auc_refit), 3),
    q2.5 = round(quantile(s$auc_refit, 0.025), 3),
    q97.5 = round(quantile(s$auc_refit, 0.975), 3),
    attenuation = round(auc_ref - median(s$auc_refit), 3))
  summ_rows[[length(summ_rows) + 1]] <- data.frame(
    scenario = sc, metric = "AUC_frozen", ref = round(auc_ref, 3),
    median = round(median(s$auc_frozen), 3),
    q2.5 = round(quantile(s$auc_frozen, 0.025), 3),
    q97.5 = round(quantile(s$auc_frozen, 0.975), 3),
    attenuation = round(auc_ref - median(s$auc_frozen), 3))
  for (kt in key_terms) {
    col <- paste0("OR_", kt)
    refv <- ref_or[kt]
    med  <- median(s[[col]])
    summ_rows[[length(summ_rows) + 1]] <- data.frame(
      scenario = sc, metric = paste0("OR_", kt),
      ref = round(refv, 3), median = round(med, 3),
      q2.5 = round(quantile(s[[col]], 0.025), 3),
      q97.5 = round(quantile(s[[col]], 0.975), 3),
      attenuation = round(med / refv, 3))
  }
}
summ_df <- do.call(rbind, summ_rows)
write.csv(summ_df, file.path(outdir, "misclassification_summary.csv"),
          row.names = FALSE)

cat0("================= 错分模拟汇总 (B=", B, ", p=", p, ") =================\n\n", sep = "")
for (sc in names(scenarios)) {
  cat0("----- ", sc, " -----\n", sep = "")
  ss <- summ_df[summ_df$scenario == sc, ]
  cat0(paste(capture.output(print(ss, row.names = FALSE)), collapse = "\n"), "\n\n")
}

close(con)
cat("完成。报告:", file.path(outdir, "module11_misclassification_report.txt"), "\n")
