# =============================================================================
# 模块 11 扩展: 预疫情 P 池敏感性延伸 + Fig3/Fig4 并列图
# A. P 池 MICE(m=20) 填补后冻结方程评估, 与 CC 对照
# B. >=40 受限模型(推导 >=40 拟合 -> 套用到 holdout >=40), 与全模型对照
# C. 重绘 Fig3 校准 / Fig4 DCA, 叠加 Holdout 曲线
# 输出: output/holdout_sensitivity.csv, output/holdout_extension.rds,
#       output/figures/Fig3_calibration.*, Fig4_DCA.*
# =============================================================================
options(stringsAsFactors = FALSE)
set.seed(20261205)
suppressPackageStartupMessages({
  library(dplyr); library(pROC); library(mice); library(ggplot2)
})

proj   <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
outdir <- file.path(proj, "output"); figdir <- file.path(outdir, "figures")
dir.create(figdir, showWarnings = FALSE, recursive = TRUE)

h   <- readRDS(file.path(outdir, "holdout_prepandemic.rds"))
dat <- h$dat; cc <- h$cc
m6  <- readRDS(file.path(outdir, "module6_fit.rds"))
coef_main <- coef(m6$fit); fmla <- m6$fmla
model_vars <- c("RIDAGEYR","race","INDFMPIR","BMXBMI","hypertension",
                "diabetes","stroke","depression_phq9")

calib_metrics <- function(y, lp, p) {
  ok <- !is.na(y) & !is.na(p) & !is.na(lp)
  y <- y[ok]; lp <- lp[ok]; p <- p[ok]
  g <- glm(y ~ lp, family = binomial())
  gc <- coef(g); names(gc) <- c("intercept","slope")
  se <- unname(summary(g)$coefficients[,2])
  s <- unname(gc["slope"]); i <- unname(gc["intercept"])
  prev <- mean(y); brier <- mean((p-y)^2); brier_null <- mean((y-prev)^2)
  lo <- loess(y ~ p, span=0.75, control=loess.control(surface="direct"))
  obs <- fitted(lo)
  c(slope=s, slope_lo=s-1.96*se[2], slope_hi=s+1.96*se[2],
    intercept=i, int_lo=i-1.96*se[1], int_hi=i+1.96*se[1],
    OE=mean(y)/mean(p), Brier=brier, Brier_skill=1-brier/brier_null,
    Emax=max(abs(obs-p)), ICI=mean((obs-p)^2))
}
auc_ci <- function(y, p, B=1000) {
  a <- as.numeric(auc(roc(y, p, quiet=TRUE))); set.seed(1)
  bs <- replicate(B, { idx <- sample(seq_along(y), replace=TRUE)
    as.numeric(auc(roc(y[idx], p[idx], quiet=TRUE))) })
  c(auc=unname(a), lo=unname(quantile(bs,.025)), hi=unname(quantile(bs,.975)))
}

# ---------- A. P 池 MICE(m=20) ----------
imp_dat <- dat[, model_vars]
bins <- c("hypertension","diabetes","stroke","depression_phq9")
for (v in bins) imp_dat[[v]] <- factor(imp_dat[[v]], levels=c(0,1))
meth <- c(RIDAGEYR="", race="", INDFMPIR="pmm", BMXBMI="pmm",
          hypertension="logreg", diabetes="logreg", stroke="logreg",
          depression_phq9="logreg")
imp <- mice(imp_dat, m=20, method=meth, seed=20261205, printFlag=FALSE)
apply_frozen <- function(d) {
  for (v in bins) d[[v]] <- as.numeric(as.character(d[[v]]))
  X <- model.matrix(~ RIDAGEYR + race + INDFMPIR + BMXBMI + hypertension +
                    diabetes + stroke + depression_phq9, data=d)
  X <- X[, names(coef_main), drop=FALSE]
  plogis(as.numeric(X %*% coef_main))
}
p_imp <- sapply(1:20, function(i) apply_frozen(complete(imp, i)))
cat("MICE 填补后预测矩阵维度:", paste(dim(p_imp), collapse=" x "), "\n")
p_pool <- rowMeans(p_imp)
y_pool <- dat$ui_modsev
auc_imp <- apply(p_imp, 2, function(pi) as.numeric(auc(roc(y_pool, pi, quiet=TRUE))))
met_mice <- calib_metrics(y_pool, qlogis(p_pool), p_pool)
cat(sprintf("MICE: n=%d 事件=%d 平均AUC=%.3f (范围 %.3f–%.3f)\n",
  nrow(dat), sum(y_pool==1, na.rm=TRUE), mean(auc_imp), min(auc_imp), max(auc_imp)))

# CC 对照(同 h 内)
met_cc <- h$met; auc_cc <- h$auc

# ---------- B. >=40 受限模型 ----------
mdat <- readRDS(file.path(outdir, "merged_deriv_val.rds"))
mdat$race <- factor(mdat$RIDRETH1, 1:5,
  c("Mexican American","Other Hispanic","Non-Hispanic White",
    "Non-Hispanic Black","Other/Multiracial"))
mdat$race <- relevel(mdat$race, ref="Non-Hispanic White")
der40 <- mdat %>% filter(cohort=="derivation", RIDAGEYR>=40)
fit_r40 <- glm(fmla, data=der40, family=binomial())
h40 <- cc %>% filter(RIDAGEYR>=40)
Xr <- model.matrix(fmla, data=h40)[, names(coef(fit_r40)), drop=FALSE]
p_r40 <- plogis(as.numeric(Xr %*% coef(fit_r40)))
y_r40 <- h40$ui_modsev
met_r40 <- calib_metrics(y_r40, qlogis(p_r40), p_r40)
auc_r40 <- auc_ci(y_r40, p_r40)
# 全模型在 holdout >=40 的既有结果
h40_full <- h$cc %>% filter(RIDAGEYR>=40)
Xf <- model.matrix(fmla, data=h40_full)[, names(coef_main), drop=FALSE]
p_f40 <- plogis(as.numeric(Xf %*% coef_main)); y_f40 <- h40_full$ui_modsev
met_f40 <- calib_metrics(y_f40, qlogis(p_f40), p_f40)
auc_f40 <- auc_ci(y_f40, p_f40)
cat(sprintf(">=40 受限模型: n=%d 事件=%d AUC=%.3f 斜率=%.3f 截距=%.3f O/E=%.3f Brier=%.4f\n",
  nrow(h40), sum(y_r40==1), auc_r40["auc"], met_r40["slope"], met_r40["intercept"],
  met_r40["OE"], met_r40["Brier"]))

# ---------- 敏感性对照表 ----------
sens_csv <- data.frame(
  Analysis = c("Holdout CC (full model)", "Holdout MICE pooled (full model)",
               "Holdout >=40, full model", "Holdout >=40, restricted >=40 model"),
  n = c(nrow(cc), nrow(dat), nrow(h40_full), nrow(h40)),
  Events = c(sum(cc$ui_modsev==1, na.rm=TRUE), sum(dat$ui_modsev==1, na.rm=TRUE),
             sum(y_f40==1, na.rm=TRUE), sum(y_r40==1, na.rm=TRUE)),
  AUC = c(sprintf("%.3f (%.3f–%.3f)", auc_cc["auc"], auc_cc["lo"], auc_cc["hi"]),
          sprintf("%.3f", mean(auc_imp)),
          sprintf("%.3f (%.3f–%.3f)", auc_f40["auc"], auc_f40["lo"], auc_f40["hi"]),
          sprintf("%.3f (%.3f–%.3f)", auc_r40["auc"], auc_r40["lo"], auc_r40["hi"])),
  Slope = c(sprintf("%.3f", met_cc["slope"]), sprintf("%.3f", met_mice["slope"]),
            sprintf("%.3f", met_f40["slope"]), sprintf("%.3f", met_r40["slope"])),
  Intercept = c(sprintf("%.3f", met_cc["intercept"]), sprintf("%.3f", met_mice["intercept"]),
            sprintf("%.3f", met_f40["intercept"]), sprintf("%.3f", met_r40["intercept"])),
  OE = c(sprintf("%.3f", met_cc["OE"]), sprintf("%.3f", met_mice["OE"]),
         sprintf("%.3f", met_f40["OE"]), sprintf("%.3f", met_r40["OE"])),
  Brier = c(sprintf("%.4f", met_cc["Brier"]), sprintf("%.4f", met_mice["Brier"]),
            sprintf("%.4f", met_f40["Brier"]), sprintf("%.4f", met_r40["Brier"])))
write.csv(sens_csv, file.path(outdir,"holdout_sensitivity.csv"), row.names=FALSE)

# ---------- C. Fig3 校准曲线(三队列) ----------
calib_dec <- function(y, p, label) {
  dec <- cut(p, breaks=quantile(p, probs=seq(0,1,0.1)), include.lowest=TRUE)
  a <- aggregate(cbind(y,p), list(dec), mean)
  data.frame(cohort=label, pred=a$p, obs=a$y)
}
m7 <- readRDS(file.path(outdir,"module7_val.rds"))
cal_der <- calib_dec(m6$cc$ui_modsev, fitted(m6$fit), "Derivation")
cal_val <- calib_dec(m7$y_val, m7$p_val, "Validation")
okh <- !is.na(y_pool)
cal_hou <- calib_dec(y_pool[okh], p_pool[okh], "Holdout 2017–Mar 2020")
cal_all <- rbind(cal_der, cal_val, cal_hou)
val_tail <- cal_val[nrow(cal_val), ]  # 最高十分位(高风险尾段)
p3 <- ggplot(cal_all, aes(pred, obs, shape=cohort, linetype=cohort)) +
  annotate("rect", xmin=0.20, xmax=Inf, ymin=0, ymax=Inf, fill="grey97", alpha=0.7) +
  geom_abline(intercept=0, slope=1, colour="grey50", linewidth=0.4) +
  geom_smooth(aes(group=cohort), se=FALSE, linewidth=0.5, colour="grey30") +
  geom_point(size=2) +
  geom_rug(data=data.frame(x=m7$p_val[m7$p_val<=0.35]), aes(x=x), sides="b",
           length=unit(0.09,"cm"), colour="grey55", alpha=0.4, inherit.aes=FALSE) +
  annotate("text", x=0.03, y=0.385, hjust=0, size=2.6,
           label="Largest local deviation (Emax 0.245)\nin the high-risk tail") +
  annotate("segment", x=0.165, y=0.375, xend=val_tail$pred, yend=val_tail$obs,
           arrow=arrow(length=unit(0.1,"cm")), colour="grey30", linewidth=0.3) +
  coord_cartesian(xlim=c(0,0.35), ylim=c(0,0.35), clip="off") +
  labs(x="Predicted probability", y="Observed proportion", shape=NULL, linetype=NULL) +
  theme_bw(base_size=11, base_family="sans") +
  theme(plot.margin=margin(t=30, r=10, b=5, l=10))
ggsave(file.path(figdir,"Fig3_calibration.pdf"), p3, width=6, height=5.5, device=cairo_pdf)
ggsave(file.path(figdir,"Fig3_calibration.png"), p3, width=6, height=5.5, dpi=600)

# ---------- Fig4 DCA(三队列) ----------
dca_nb <- function(y, p, th) {
  P <- length(y); prev <- mean(y)
  nb <- sapply(th, function(pt) { hi <- p>=pt
    TP <- sum(hi & y==1); FP <- sum(hi & y==0); TP/P - (pt/(1-pt))*FP/P })
  data.frame(threshold=th, nb=nb, all=prev-(th/(1-th))*(1-prev), none=0)
}
th <- seq(0.01, 0.30, by=0.01)
d_der <- dca_nb(m6$cc$ui_modsev, fitted(m6$fit), th); d_der$cohort <- "Derivation"
d_val <- dca_nb(m7$y_val, m7$p_val, th); d_val$cohort <- "Validation"
d_hou <- dca_nb(y_pool[okh], p_pool[okh], th); d_hou$cohort <- "Holdout 2017–Mar 2020"
d_all <- rbind(d_der, d_val, d_hou)
p4 <- ggplot(d_all, aes(threshold, nb, linetype=cohort, shape=cohort)) +
  annotate("rect", xmin=0.06, xmax=0.20, ymin=-Inf, ymax=Inf, fill="grey95", alpha=0.6) +
  geom_line(linewidth=0.5) +
  geom_line(aes(y=all, colour="Treat all"), linewidth=0.4, linetype="dashed") +
  geom_line(aes(y=none, colour="Treat none"), linewidth=0.4) +
  scale_color_manual(values = c("Treat all" = "#B03A2E", "Treat none" = "#17A2B8")) +
  geom_vline(xintercept=c(0.06,0.20), colour="grey60", linewidth=0.3, linetype="dotted") +
  labs(x="Threshold probability", y="Net benefit", linetype=NULL, shape=NULL, colour=NULL) +
  coord_cartesian(ylim=c(-0.05,0.12)) + theme_bw(base_size=11, base_family="sans")
ggsave(file.path(figdir,"Fig4_DCA.pdf"), p4, width=6, height=5.5, device=cairo_pdf)
ggsave(file.path(figdir,"Fig4_DCA.png"), p4, width=6, height=5.5, dpi=600)

saveRDS(list(met_mice=met_mice, auc_imp=auc_imp, met_r40=met_r40, auc_r40=auc_r40,
             met_f40=met_f40, auc_f40=auc_f40, sens_csv=sens_csv),
        file.path(outdir,"holdout_extension.rds"))
cat("完成: holdout_sensitivity.csv, Fig3/Fig4 已重绘\n")
