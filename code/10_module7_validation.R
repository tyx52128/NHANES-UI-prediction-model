# =============================================================================
# 模块 7: 冻结方程 + 时间外部验证(2013-2018)
# 零变量重选 / 零重训 / 零重校准; 评估 AUC(bootstrap CI)、校准斜率/截距、Brier、HL、DCA
# 输出: output/module7_report.txt, output/module7_val.rds
# =============================================================================
options(stringsAsFactors = FALSE)
set.seed(20261205)
library(dplyr); library(pROC); library(glmnet)

proj   <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
outdir <- file.path(proj, "output")
con <- file(file.path(outdir, "module7_report.txt"), open = "wt", encoding = "UTF-8")
cat0 <- function(...) { cat(...); cat(..., file = con, append = TRUE) }

dat <- readRDS(file.path(outdir, "merged_deriv_val.rds"))
dat$race <- factor(dat$RIDRETH1, levels = 1:5,
  labels = c("Mexican American", "Other Hispanic", "Non-Hispanic White",
             "Non-Hispanic Black", "Other/Multiracial"))
dat$race <- relevel(dat$race, ref = "Non-Hispanic White")

m6 <- readRDS(file.path(outdir, "module6_fit.rds"))
fit <- m6$fit; fmla <- m6$fmla
coef_main <- coef(fit)

model_vars <- c("RIDAGEYR", "race", "INDFMPIR", "BMXBMI",
                "hypertension", "diabetes", "stroke", "depression_phq9")

val <- dat %>% filter(cohort == "validation")
vcc <- val[complete.cases(val[, c(model_vars, "ui_modsev")]), ]
cat0(sprintf("验证队列 n=%d, 完整病例 n=%d (排除缺失 %d)\n",
             nrow(val), nrow(vcc), nrow(val)-nrow(vcc)))
cat0(sprintf("验证 CC 事件数=%d (事件率 %.2f%%)\n\n",
             sum(vcc$ui_modsev == 1), 100*mean(vcc$ui_modsev)))

# ---- 冻结线性预测子 ----
X_val <- model.matrix(fmla, data = vcc)
X_val <- X_val[, names(coef_main), drop = FALSE]
lp_val <- as.numeric(X_val %*% coef_main)
p_val  <- plogis(lp_val)
y_val  <- vcc$ui_modsev

# ---- 区分度 AUC + bootstrap 1000 CI ----
roc_val <- roc(y_val, p_val, quiet = TRUE)
auc_val <- as.numeric(auc(roc_val))
set.seed(1)
aucs <- replicate(1000, {
  idx <- sample(seq_along(y_val), replace = TRUE)
  as.numeric(auc(roc(y_val[idx], p_val[idx], quiet = TRUE)))
})
auc_ci <- quantile(aucs, c(0.025, 0.975))
cat0(sprintf("验证队列 AUC = %.3f (95%%CI %.3f–%.3f)\n", auc_val, auc_ci[1], auc_ci[2]))

# ---- 校准: 截距(校准在大样本) + 斜率 ----
cal <- glm(y_val ~ lp_val, family = binomial())
cal_int <- coef(cal)[1]; cal_slope <- coef(cal)[2]
cat0(sprintf("校准截距 = %.3f; 校准斜率 = %.3f\n", cal_int, cal_slope))

# ---- Brier ----
brier <- mean((p_val - y_val)^2)
cat0(sprintf("Brier = %.4f\n", brier))

# ---- Hosmer-Lemeshow ----
hl <- tryCatch({
  h <- ResourceSelection::hoslem.test(y_val, p_val, g = 10)
  sprintf("HL χ²=%.3f, p=%.4f", h$statistic, h$p.value)
}, error = function(e) "HL 计算失败")
cat0("Hosmer-Lemeshow: ", hl, "\n\n")

# ---- DCA 净获益 ----
thresholds <- seq(0.01, 0.50, by = 0.01)
dca_nb <- function(y, p, th) {
  P <- length(y); prev <- mean(y)
  nb_model <- sapply(th, function(pt) {
    hi <- p >= pt
    TP <- sum(hi & y == 1); FP <- sum(hi & y == 0)
    TP/P - (pt/(1-pt))*FP/P
  })
  nb_all <- prev - (th/(1-th))*(1-prev)
  data.frame(threshold = th, nb_model = nb_model, nb_all = nb_all, nb_none = 0)
}
dca_val <- dca_nb(y_val, p_val, thresholds)
cat0("DCA 净获益(阈值 0.05/0.10/0.20):\n")
for (pt in c(0.05, 0.10, 0.20)) {
  r <- dca_val[abs(dca_val$threshold-pt) < 1e-9, ]
  cat0(sprintf("  pt=%.2f: model NB=%.4f, treat-all NB=%.4f\n", pt, r$nb_model, r$nb_all))
}

# ---- 汇总对照 ----
cat0("\n==== 推导 vs 验证 性能对照 ====\n")
cat0(sprintf("推导表观 AUC=%.3f; 验证 AUC=%.3f (%.3f–%.3f)\n",
             m6$auc_apparent, auc_val, auc_ci[1], auc_ci[2]))

saveRDS(list(p_val = p_val, lp_val = lp_val, y_val = y_val, vcc = vcc,
             auc = auc_val, auc_ci = as.numeric(auc_ci),
             cal_intercept = cal_int, cal_slope = cal_slope,
             brier = brier, dca = dca_val, coef_main = coef_main),
        file.path(outdir, "module7_val.rds"))
close(con)
cat("完成。报告:", file.path(outdir, "module7_report.txt"), "\n")
