# 独立复算抽查: >=40 受限模型 + MICE  pooled AUC, 与 holdout_sensitivity.csv 对照
options(stringsAsFactors = FALSE)
suppressPackageStartupMessages({library(dplyr); library(pROC); library(mice)})
outdir <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat/output"
h <- readRDS(file.path(outdir,"holdout_prepandemic.rds")); dat <- h$dat; cc <- h$cc
m6 <- readRDS(file.path(outdir,"module6_fit.rds")); cf <- coef(m6$fit); fmla <- m6$fmla
model_vars <- c("RIDAGEYR","race","INDFMPIR","BMXBMI","hypertension",
                "diabetes","stroke","depression_phq9")

# --- >=40 受限模型(独立重拟合推导>=40) ---
mdat <- readRDS(file.path(outdir,"merged_deriv_val.rds"))
mdat$race <- factor(mdat$RIDRETH1,1:5,c("Mexican American","Other Hispanic",
  "Non-Hispanic White","Non-Hispanic Black","Other/Multiracial"))
mdat$race <- relevel(mdat$race,"Non-Hispanic White")
der40 <- mdat %>% filter(cohort=="derivation", RIDAGEYR>=40)
fit_r <- glm(fmla, data=der40, family=binomial())
h40 <- cc %>% filter(RIDAGEYR>=40)
Xr <- model.matrix(fmla, data=h40)[, names(coef(fit_r)), drop=FALSE]
p_r <- plogis(as.numeric(Xr %*% coef(fit_r))); y_r <- h40$ui_modsev
auc_r <- as.numeric(auc(roc(y_r,p_r,quiet=TRUE)))
g <- glm(y_r ~ qlogis(p_r), family=binomial())
cat(sprintf("独立复算 >=40 受限: AUC=%.3f 斜率=%.3f 截距=%.3f O/E=%.3f Brier=%.4f\n",
  auc_r, coef(g)[2], coef(g)[1], mean(y_r)/mean(p_r), mean((p_r-y_r)^2)))

# --- MICE pooled AUC(m=10) ---
imp_dat <- dat[, model_vars]
bins <- c("hypertension","diabetes","stroke","depression_phq9")
for (v in bins) imp_dat[[v]] <- factor(imp_dat[[v]], levels=c(0,1))
meth <- c(RIDAGEYR="",race="",INDFMPIR="pmm",BMXBMI="pmm",hypertension="logreg",
          diabetes="logreg",stroke="logreg",depression_phq9="logreg")
imp <- mice(imp_dat, m=10, method=meth, seed=7, printFlag=FALSE)
auc_imp <- sapply(1:10, function(i) {
  d <- complete(imp,i)
  for (v in bins) d[[v]] <- as.numeric(as.character(d[[v]]))
  X <- model.matrix(~ RIDAGEYR+race+INDFMPIR+BMXBMI+hypertension+diabetes+stroke+depression_phq9, data=d)
  pp <- plogis(as.numeric(X[,names(cf),drop=FALSE] %*% cf))
  as.numeric(auc(roc(dat$ui_modsev, pp, quiet=TRUE)))
})
cat(sprintf("独立复算 MICE 平均 AUC=%.3f (范围 %.3f–%.3f)\n",
  mean(auc_imp), min(auc_imp), max(auc_imp)))
cat("对照 CSV: >=40 受限 AUC 0.737 / 斜率 0.933 / 截距 0.329 / O/E 1.457 / Brier 0.1085; MICE AUC 0.793\n")
