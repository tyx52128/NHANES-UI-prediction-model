# =============================================================================
# 模块 8: 敏感性分析套件
# 8.1 CC vs MICE(m=20, Rubin 合并)
# 8.2 剔除 DIQ010 code3(临界/前期 387 例)
# 8.3 ISI 替代映射(code5 并入次高档) + 替代结局 ui_ge8
# 8.4 验证队列重校准(仅敏感性, 非主模型)
# 8.5 预设亚组交互(BH FDR 校正)
# 输出: output/module8_report.txt, output/module8_sens.rds
# =============================================================================
options(stringsAsFactors = FALSE)
set.seed(20261205)
library(dplyr); library(mice); library(pROC)

proj   <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
outdir <- file.path(proj, "output")
con <- file(file.path(outdir, "module8_report.txt"), open = "wt", encoding = "UTF-8")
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
fit_cc <- glm(fmla, data = cc, family = binomial())
or_tab <- function(f) {
  ci <- exp(confint(f))
  cb <- cbind(OR = exp(coef(f)), lo = ci[, 1], hi = ci[, 2])
  data.frame(Term = rownames(cb), round(cb, 3), p = signif(coef(summary(f))[, 4], 3),
             row.names = NULL)
}
auc_of <- function(f) as.numeric(auc(roc(f$y, fitted(f), quiet = TRUE)))

cat0("================= 模块 8 敏感性分析 =================\n\n")

# ---------- 8.1 CC vs MICE(m=20) ----------
cat0("----- 8.1 完整病例 vs MICE(m=20) -----\n")
imp_vars <- c("RIDAGEYR", "race", "INDFMPIR", "BMXBMI", "hypertension",
              "diabetes", "stroke", "depression_phq9", "ui_modsev")
imp_dat <- deriv[, imp_vars]
meth <- c(RIDAGEYR = "", race = "", INDFMPIR = "pmm", BMXBMI = "pmm",
          hypertension = "logreg", diabetes = "logreg", stroke = "logreg",
          depression_phq9 = "logreg", ui_modsev = "")
imp <- mice(imp_dat, m = 20, method = meth, seed = 20261205, printFlag = FALSE)
fits <- lapply(1:20, function(i) glm(fmla, data = complete(imp, i), family = binomial()))

# Rubin 合并
m <- 20
coefs <- sapply(fits, coef)
vars  <- sapply(fits, function(f) diag(vcov(f)))
qbar <- rowMeans(coefs); ubar <- rowMeans(vars)
B <- apply(coefs, 1, var)
Tvar <- ubar + (1 + 1/m) * B
se <- sqrt(Tvar); z <- qbar/se
pool <- data.frame(Term = names(qbar), OR = exp(qbar),
                   lo = exp(qbar - 1.96*se), hi = exp(qbar + 1.96*se),
                   p = signif(2*pnorm(-abs(z)), 3), row.names = NULL)
imp_auc <- sapply(fits, auc_of)

cat0(sprintf("CC: n=%d 事件=%d AUC=%.3f\n", nrow(cc), sum(cc$ui_modsev==1), auc_of(fit_cc)))
cat0(sprintf("MICE: 平均 AUC=%.3f (范围 %.3f–%.3f)\n\n", mean(imp_auc), min(imp_auc), max(imp_auc)))
cat0("CC 主模型 OR:\n"); cat0(paste(capture.output(print(or_tab(fit_cc), row.names=FALSE)), collapse="\n"), "\n\n")
cat0("MICE Rubin 合并 OR:\n"); cat0(paste(capture.output(print(pool, row.names=FALSE)), collapse="\n"), "\n\n")

# ---------- 8.2 剔除 DIQ code3 ----------
cat0("----- 8.2 剔除 DIQ010=3(临界/前期) -----\n")
d2 <- deriv %>% filter(!(DIQ010 == 3))
cc2 <- d2[complete.cases(d2[, c(model_vars, "ui_modsev")]), ]
fit2 <- glm(fmla, data = cc2, family = binomial())
cat0(sprintf("剔除 code3 后: n=%d 事件=%d AUC=%.3f\n", nrow(cc2), sum(cc2$ui_modsev==1), auc_of(fit2)))
or2 <- or_tab(fit2)
cat0("糖尿病 OR(剔除 code3): ",
     or2$OR[or2$Term=="diabetes"], " (", or2$lo[or2$Term=="diabetes"], "–",
     or2$hi[or2$Term=="diabetes"], ") p=", or2$p[or2$Term=="diabetes"], "\n\n", sep="")

# ---------- 8.3 替代映射 + 替代结局 ----------
cat0("----- 8.3a ISI 替代映射(code5 并入次高档 3) -----\n")
freq_alt <- case_when(deriv$KIQ005 == 2 ~ 1L, deriv$KIQ005 == 3 ~ 2L,
                      deriv$KIQ005 == 4 ~ 3L, deriv$KIQ005 == 5 ~ 3L, TRUE ~ NA_integer_)
amt <- case_when(deriv$KIQ010 == 1 ~ 1L, deriv$KIQ010 == 2 ~ 2L,
                 deriv$KIQ010 == 3 ~ 3L, TRUE ~ NA_integer_)
isi_alt <- ifelse(deriv$KIQ005 == 1, 0L, freq_alt * amt)
ui_alt <- as.integer(isi_alt >= 3)
cat0(sprintf("主映射中重度事件=%d; 替代映射事件=%d\n",
             sum(deriv$ui_modsev==1, na.rm=TRUE), sum(ui_alt==1, na.rm=TRUE)))
d3 <- deriv; d3$ui_alt <- ui_alt
cc3 <- d3[complete.cases(d3[, c(model_vars, "ui_alt")]), ]
fmla_alt <- as.formula(paste("ui_alt ~", paste(model_vars, collapse=" + ")))
fit3 <- glm(fmla_alt, data = cc3, family = binomial())
cat0(sprintf("替代映射模型 AUC=%.3f\n", auc_of(fit3)))
or3 <- or_tab(fit3)
cat0("替代映射关键 OR: 年龄 ", or3$OR[or3$Term=="RIDAGEYR"],
     " 抑郁 ", or3$OR[or3$Term=="depression_phq9"],
     " 黑人 ", or3$OR[grepl("Black",or3$Term)], "\n\n", sep="")

cat0("----- 8.3b 替代结局 ISI≥8(重度及以上) -----\n")
fit_g8 <- glm(as.formula(paste("ui_ge8 ~", paste(model_vars, collapse=" + "))),
              data = cc, family = binomial())
cat0(sprintf("ui_ge8 事件=%d AUC=%.3f\n", sum(cc$ui_ge8==1, na.rm=TRUE), auc_of(fit_g8)))
org8 <- or_tab(fit_g8)
cat0(paste(capture.output(print(org8, row.names=FALSE)), collapse="\n"), "\n\n")

# ---------- 8.4 验证队列重校准(敏感性) ----------
cat0("----- 8.4 验证队列重校准(仅敏感性, 非主模型) -----\n")
m7 <- readRDS(file.path(outdir, "module7_val.rds"))
y_val <- m7$y_val; lp_val <- m7$lp_val; p_val <- m7$p_val
cal <- glm(y_val ~ lp_val, family = binomial())
b0 <- coef(cal)[1]; b1 <- coef(cal)[2]
lp2 <- b1*lp_val + b0; p2 <- plogis(lp2)
brier0 <- mean((p_val - y_val)^2); brier1 <- mean((p2 - y_val)^2)
cat0(sprintf("重校准截距=%.3f 斜率=%.3f\n", b0, b1))
cat0(sprintf("Brier 校准前=%.4f 校准后=%.4f; AUC 不受重校准影响=%.3f\n\n",
             brier0, brier1, as.numeric(auc(roc(y_val, p_val, quiet=TRUE)))))

# ---------- 8.5 预设亚组交互(BH FDR) ----------
cat0("----- 8.5 亚组交互检验(BH FDR) -----\n")
cc$age_grp <- cut(cc$RIDAGEYR, c(19,39,59,150), labels=c("20-39","40-59",">=60"))
cc$bmi_cat <- cut(cc$BMXBMI, c(0,25,30,Inf), labels=c("<25","25-29.9",">=30"))
modifiers <- list(age_grp="age_grp", race="race", bmi_cat="bmi_cat",
                  diabetes="diabetes", depression_phq9="depression_phq9")
int_rows <- list()
for (nm in names(modifiers)) {
  G <- modifiers[[nm]]
  f_int <- as.formula(paste("ui_modsev ~ RIDAGEYR + race + INDFMPIR + BMXBMI +",
    "hypertension + diabetes + stroke + depression_phq9 +", G,
    "+ RIDAGEYR:", G, "+ depression_phq9:", G))
  fi <- glm(f_int, data = cc, family = binomial())
  sm <- coef(summary(fi))
  int_terms <- grep(":", rownames(sm), value = TRUE)
  for (t in int_terms) int_rows[[length(int_rows)+1]] <-
    data.frame(modifier = nm, term = t, p = sm[t, 4])
}
int_df <- do.call(rbind, int_rows)
int_df$FDR <- p.adjust(int_df$p, method = "BH")
int_df$p <- signif(int_df$p, 3); int_df$FDR <- signif(int_df$FDR, 3)
cat0(paste(capture.output(print(int_df, row.names=FALSE)), collapse="\n"), "\n")
cat0("\n交互项 FDR<0.05 个数: ", sum(int_df$FDR < 0.05), "\n", sep="")

saveRDS(list(pool = pool, fit2 = fit2, or2 = or2, fit3 = fit3, or3 = or3,
             fit_g8 = fit_g8, org8 = org8, int_df = int_df,
             imp_auc = imp_auc, recal = c(intercept=b0, slope=b1, brier0=brier0, brier1=brier1)),
        file.path(outdir, "module8_sens.rds"))
close(con)
cat("完成。报告:", file.path(outdir, "module8_report.txt"), "\n")
