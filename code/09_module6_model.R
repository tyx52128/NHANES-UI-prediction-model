# =============================================================================
# 模块 6: 推导队列建模(路径 A)
# 读取已清洗 RDS -> 完整病例 -> LASSO(alpha=1, 10折CV) 选变量 -> 年龄强制保留
# -> 重拟合普通 logistic -> OR(95%CI) -> RCS 非线性检验
# 输出: output/module6_report.txt, output/module6_fit.rds
# =============================================================================
options(stringsAsFactors = FALSE)
set.seed(20261205)
library(dplyr); library(glmnet); library(pROC); library(rms)

proj   <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
outdir <- file.path(proj, "output")
con <- file(file.path(outdir, "module6_report.txt"), open = "wt", encoding = "UTF-8")
cat0 <- function(...) { cat(...); cat(..., file = con, append = TRUE) }

dat <- readRDS(file.path(outdir, "merged_deriv_val.rds"))
dat$wt   <- dat$WTMEC2YR / 3
dat$race <- factor(dat$RIDRETH1, levels = 1:5,
  labels = c("Mexican American", "Other Hispanic", "Non-Hispanic White",
             "Non-Hispanic Black", "Other/Multiracial"))
dat$race <- relevel(dat$race, ref = "Non-Hispanic White")

deriv <- dat %>% filter(cohort == "derivation")
model_vars <- c("RIDAGEYR", "race", "INDFMPIR", "BMXBMI",
                "hypertension", "diabetes", "stroke", "depression_phq9")

# ---- 完整病例主分析(MICE 敏感性见模块 8) ----
cc <- deriv[complete.cases(deriv[, c(model_vars, "ui_modsev")]), ]
cat0(sprintf("推导队列 n=%d, 完整病例 n=%d (排除缺失 %d)\n", nrow(deriv), nrow(cc), nrow(deriv)-nrow(cc)))
cat0(sprintf("完整病例事件数=%d (事件率 %.2f%%)\n\n",
             sum(cc$ui_modsev == 1), 100*mean(cc$ui_modsev)))

# ---- 设计矩阵 ----
fmla_x <- ~ RIDAGEYR + race + INDFMPIR + BMXBMI + hypertension +
           diabetes + stroke + depression_phq9
x <- model.matrix(fmla_x, data = cc)[, -1]
y <- cc$ui_modsev

# ---- LASSO 10 折交叉验证 ----
cv <- cv.glmnet(x, y, family = "binomial", alpha = 1, nfolds = 10, standardize = TRUE)
co_lam <- coef(cv, s = "lambda.min")
nz <- rownames(co_lam)[which(co_lam[, 1] != 0)]
nz <- setdiff(nz, "(Intercept)")
cat0("LASSO lambda.min =", round(cv$lambda.min, 5), "\n")
cat0("LASSO 非零列:", paste(nz, collapse = ", "), "\n\n")

# 哑变量映射回基础变量; 年龄预声明强制保留
dummy2base <- function(col) if (grepl("^race", col)) "race" else col
sel_base <- unique(c("RIDAGEYR", vapply(nz, dummy2base, character(1))))
cat0("入模基础变量(年龄强制保留):", paste(sel_base, collapse = ", "), "\n\n")

# ---- 重拟合普通 logistic(可解释、可列线图) ----
fmla <- as.formula(paste("ui_modsev ~", paste(sel_base, collapse = " + ")))
fit <- glm(fmla, data = cc, family = binomial())

or_tab <- cbind(OR = exp(coef(fit)), exp(confint(fit)))
colnames(or_tab) <- c("OR", "95%CI_low", "95%CI_high")
p_tab <- coef(summary(fit))[, 4]
or_tab <- data.frame(Term = rownames(or_tab), round(or_tab, 3), p = signif(p_tab, 3),
                     row.names = NULL)
cat0("==== 主模型 OR(95%CI) ====\n")
cat0(paste(capture.output(print(or_tab, row.names = FALSE)), collapse = "\n"), "\n\n")

# ---- 推导队列表观区分度 ----
p_cc <- fitted(fit)
roc_cc <- roc(cc$ui_modsev, p_cc, quiet = TRUE)
auc_cc <- as.numeric(auc(roc_cc))
cat0(sprintf("推导队列表观 AUC = %.3f\n\n", auc_cc))

# ---- RCS 非线性检验(年龄/BMI) ----
fit_rcs <- lrm(ui_modsev ~ rcs(RIDAGEYR, 4) + race + INDFMPIR + rcs(BMXBMI, 4) +
                  hypertension + diabetes + stroke + depression_phq9, data = cc)
an_rcs <- anova(fit_rcs)
cat0("==== RCS 非线性 anova(非线性项 p) ====\n")
cat0(paste(capture.output(print(an_rcs)), collapse = "\n"), "\n")

# ---- 落盘 ----
saveRDS(list(fit = fit, cc = cc, sel_base = sel_base, cv = cv,
             fmla = fmla, auc_apparent = auc_cc, fit_rcs = fit_rcs),
        file.path(outdir, "module6_fit.rds"))
close(con)
cat("完成。报告:", file.path(outdir, "module6_report.txt"), "\n")
