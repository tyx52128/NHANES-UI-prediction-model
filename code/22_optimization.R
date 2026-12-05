# =============================================================================
# 22_optimization.R —— 按审稿意见落地: 模型阶梯/NRI/IDI、校准指标、亚组、年龄层、DCA阈值
# 输出: output/opt_*.csv + output/opt_results.rds
# =============================================================================
options(stringsAsFactors = FALSE); set.seed(20261205)
library(dplyr); library(pROC)
proj <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
out  <- file.path(proj,"output")

dat <- readRDS(file.path(out,"merged_deriv_val.rds"))
dat$race <- factor(dat$RIDRETH1, levels=1:5,
  labels=c("Mexican American","Other Hispanic","Non-Hispanic White",
           "Non-Hispanic Black","Other/Multiracial"))
dat$race <- relevel(dat$race, ref="Non-Hispanic White")
deriv <- dat %>% filter(cohort=="derivation"); val <- dat %>% filter(cohort=="validation")

mv <- c("RIDAGEYR","race","INDFMPIR","BMXBMI","hypertension","diabetes","stroke","depression_phq9")
cc  <- deriv[complete.cases(deriv[,c(mv,"ui_modsev")]),]
vcc <- val[complete.cases(val[,c(mv,"ui_modsev")]),]
ycc <- cc$ui_modsev; yv <- vcc$ui_modsev

fit_auc <- function(form, data, y) {
  f <- glm(form, data=data, family=binomial())
  list(fit=f, auc=as.numeric(auc(roc(y, fitted(f), quiet=TRUE))))
}
pred_val <- function(fit, d) plogis(predict(fit, d, type="link"))

# ---------- 1. 模型阶梯(推导表观 + 冻结验证 AUC) ----------
models <- list(
  M0_age      = ui_modsev ~ RIDAGEYR,
  M1_demo     = ui_modsev ~ RIDAGEYR + race + INDFMPIR,
  M2_body     = ui_modsev ~ RIDAGEYR + race + INDFMPIR + BMXBMI,
  M3_full     = ui_modsev ~ RIDAGEYR + race + INDFMPIR + BMXBMI + hypertension + diabetes + stroke + depression_phq9,
  P1_simple   = ui_modsev ~ RIDAGEYR + BMXBMI + depression_phq9,
  P2_pars     = ui_modsev ~ RIDAGEYR + race + BMXBMI + depression_phq9)

ladder <- list(); fits <- list()
for (nm in names(models)) {
  fa <- glm(models[[nm]], data=cc, family=binomial())
  auc_d <- as.numeric(auc(roc(ycc, fitted(fa), quiet=TRUE)))
  pv <- pred_val(fa, vcc)
  av <- as.numeric(auc(roc(yv, pv, quiet=TRUE)))
  fits[[nm]] <- list(fit=fa, p_cc=fitted(fa), p_val=pv)
  ladder[[nm]] <- data.frame(Model=nm, Variables=deparse(models[[nm]])[3],
    AUC_deriv=round(auc_d,3), AUC_validation=round(av,3), n_deriv=nrow(cc), events_deriv=sum(ycc))
}
ladder <- do.call(rbind, ladder)
ladder$DeltaAUC_vs_full_val <- round(ladder$AUC_validation - ladder["M3_full","AUC_validation"], 3)
write.csv(ladder, file.path(out,"opt_ladder.csv"), row.names=FALSE)

# ---------- 2. NRI / IDI (验证集, 新模型 vs 参照) ----------
idi_nri <- function(p0, p1, y) {
  ev <- y==1; ct <- y==0
  idis <- mean(p1[ev]-p0[ev]) - mean(p1[ct]-p0[ct])
  up_ev <- mean(p1[ev]>p0[ev]); dn_ev <- mean(p1[ev]<p0[ev])
  up_ct <- mean(p1[ct]>p0[ct]); dn_ct <- mean(p1[ct]<p0[ct])
  nri <- (up_ev-dn_ev) + (dn_ct-up_ct)
  c(IDI=idis, NRI=nri,
    up_event=up_ev, down_event=dn_ev, up_control=up_ct, down_control=dn_ct)
}
nri_row <- function(comp, p0, p1, y) {
  v <- idi_nri(p0, p1, y)
  data.frame(Comparison=comp, IDI=unname(v["IDI"]), NRI=unname(v["NRI"]),
    up_event=unname(v["up_event"]), down_event=unname(v["down_event"]),
    up_control=unname(v["up_control"]), down_control=unname(v["down_control"]))
}
comp <- rbind(
  nri_row("Full vs Age-only (M3 vs M0)", fits$M0_age$p_val, fits$M3_full$p_val, yv),
  nri_row("Parsimonious vs Full (P2 vs M3)", fits$M3_full$p_val, fits$P2_pars$p_val, yv))
write.csv(comp, file.path(out,"opt_nri_idi.csv"), row.names=FALSE)

# ---------- 3. 校准指标(验证为主; 推导表观 + bootstrap 校正斜率) ----------
calib_metrics <- function(y, lp, p) {
  g <- glm(y ~ lp, family=binomial())
  s <- coef(g)[2]; i <- coef(g)[1]
  se <- summary(g)$coefficients[,2]
  prev <- mean(y)
  brier <- mean((p-y)^2); brier_null <- mean((y-prev)^2)
  lo <- loess(y ~ p, span=0.75, control=loess.control(surface="direct"))
  obs <- fitted(lo)
  emax <- max(abs(obs-p)); ici <- mean((obs-p)^2)
  c(slope=s, slope_lo=s-1.96*se[2], slope_hi=s+1.96*se[2],
    intercept=i, int_lo=i-1.96*se[1], int_hi=i+1.96*se[1],
    OE=mean(y)/mean(p), Brier=brier, Brier_skill=1-brier/brier_null,
    Emax=emax, ICI=ici)
}
cal_v <- calib_metrics(yv, m7_lp <- qlogis(fits$M3_full$p_val), fits$M3_full$p_val)
# 推导表观
lp_cc <- qlogis(fits$M3_full$p_cc)
cal_d <- calib_metrics(ycc, lp_cc, fits$M3_full$p_cc)

# bootstrap 校正校准斜率(固定预测变量集; 选择过程不确定性见局限)
X <- model.matrix(models$M3_full, data=cc)
B <- 500; opt_sl <- numeric(B)
for (b in seq_len(B)) {
  idx <- sample(seq_len(nrow(cc)), replace=TRUE)
  beta <- coef(glm.fit(X[idx,], ycc[idx], family=binomial()))
  lp_b <- X[idx,] %*% beta; lp_o <- X %*% beta
  sb <- coef(glm.fit(cbind(1, lp_b), ycc[idx], family=binomial()))[2]
  so <- coef(glm.fit(cbind(1, lp_o), ycc, family=binomial()))[2]
  opt_sl[b] <- sb - so
}
slope_corrected <- 1 - mean(opt_sl)

cal_tbl <- data.frame(
  Metric=c("Calibration slope (95%CI)","Calibration intercept (95%CI)","O/E ratio",
           "Brier score","Brier skill score (vs prevalence)","Emax","ICI",
           "Calibration slope, bootstrap-corrected (B=500)"),
  Derivation=c(sprintf("%.3f (%.3f–%.3f, apparent by construction)", cal_d[1],cal_d[2],cal_d[3]),
    "—", sprintf("%.3f",mean(ycc)/mean(fits$M3_full$p_cc)),
    sprintf("%.4f",cal_d[8]), sprintf("%.3f",cal_d[9]), sprintf("%.4f",cal_d[10]), sprintf("%.5f",cal_d[11]),
    sprintf("%.3f",slope_corrected)),
  Validation=c(sprintf("%.3f (%.3f–%.3f)", cal_v[1],cal_v[2],cal_v[3]),
    sprintf("%.3f (%.3f–%.3f)", cal_v[4],cal_v[5],cal_v[6]), sprintf("%.3f",cal_v[7]),
    sprintf("%.4f",cal_v[8]), sprintf("%.3f",cal_v[9]), sprintf("%.4f",cal_v[10]), sprintf("%.5f",cal_v[11]), "—"))
write.csv(cal_tbl, file.path(out,"opt_calibration.csv"), row.names=FALSE)

# ---------- 4. 亚组表现(验证集 AUC) ----------
sub_auc <- function(d, gvar, glab) {
  lv <- if (is.factor(d[[gvar]])) levels(d[[gvar]]) else sort(unique(d[[gvar]]))
  do.call(rbind, lapply(lv, function(l) {
    dd <- d[d[[gvar]]==l,]; ev <- sum(dd$ui_modsev==1)
    au <- if (ev>=20) as.numeric(auc(roc(dd$ui_modsev, fits$M3_full$p_val[dd$ui_modsev*0+which(rownames(vcc)==rownames(dd))], quiet=TRUE))) else NA
    data.frame(Subgroup=glab, Level=as.character(l), n=nrow(dd), Events=ev, AUC=round(au,3))
  }))
}
vcc$age_band <- cut(vcc$RIDAGEYR, c(19,39,59,150), labels=c("20-39","40-59",">=60"))
vcc$diabetes_f <- factor(vcc$diabetes, labels=c("No","Yes"))
vcc$htn_f <- factor(vcc$hypertension, labels=c("No","Yes"))
vcc$dep_f <- factor(vcc$depression_phq9, labels=c("No","Yes"))
# 亚组表: 按 vcc 行序取预测, 事件>=20 才算 AUC
pval <- fits$M3_full$p_val
sub_rows <- list()
add_sub <- function(label, d, g) {
  lv <- if(is.factor(d[[g]])) levels(d[[g]]) else sort(unique(d[[g]]))
  for(l in lv){ ii <- which(d[[g]]==l); ev<-sum(d$ui_modsev[ii])
    au <- if(ev>=20) round(as.numeric(auc(roc(d$ui_modsev[ii], pval[ii], quiet=TRUE))),3) else NA
    sub_rows[[length(sub_rows)+1]]<<-data.frame(Subgroup=label, Level=as.character(l), n=length(ii), Events=ev, AUC=au) }
}
add_sub("Age band", vcc, "age_band"); add_sub("Race", vcc, "race")
add_sub("Diabetes", vcc, "diabetes_f"); add_sub("Hypertension", vcc, "htn_f"); add_sub("Depression", vcc, "dep_f")
sub_tbl <- do.call(rbind, sub_rows)
write.csv(sub_tbl, file.path(out,"opt_subgroup.csv"), row.names=FALSE)

# ---------- 5. 年龄层校准(验证集) ----------
age_band <- vcc$age_band
ab <- do.call(rbind, lapply(levels(age_band), function(l){
  ii <- which(age_band==l)
  data.frame(Age_band=l, n=length(ii), Events=sum(vcc$ui_modsev[ii]),
    Observed_pct=round(100*mean(vcc$ui_modsev[ii]),1),
    Predicted_pct=round(100*mean(pval[ii]),1),
    OE=round(mean(vcc$ui_modsev[ii])/mean(pval[ii]),2))
}))
write.csv(ab, file.path(out,"opt_ageband_calibration.csv"), row.names=FALSE)

# ---------- 6. DCA 临床阈值表 ----------
dca_thresh <- function(y, p, th) {
  P <- length(y); prev <- mean(y)
  do.call(rbind, lapply(th, function(pt){
    hi <- p>=pt; TP<-sum(hi&y==1); FP<-sum(hi&y==0); FN<-sum(!hi&y==1)
    nb <- TP/P - (pt/(1-pt))*FP/P
    nb_all <- prev - (pt/(1-pt))*(1-prev)
    eval_model <- mean(hi)*1000; eval_all <- 1000
    data.frame(Threshold=pt, NB_model=round(nb,4), NB_treat_all=round(nb_all,4),
      NB_diff=round(nb-nb_all,4), Evaluated_per_1000=round(eval_model,0),
      Missed_per_1000=round(FN/P*1000,1), Avoided_vs_treatall_per_1000=round(eval_all-eval_model,0))
  }))
}
ths <- c(0.06,0.10,0.15,0.20)
dca_d <- dca_thresh(ycc, fits$M3_full$p_cc, ths); dca_d$Cohort <- "Derivation"
dca_v <- dca_thresh(yv, pval, ths); dca_v$Cohort <- "Validation"
dca_tbl <- rbind(dca_d, dca_v) %>% select(Cohort, everything())
write.csv(dca_tbl, file.path(out,"opt_dca_threshold.csv"), row.names=FALSE)

saveRDS(list(fits=fits, ladder=ladder, comp=comp, cal_tbl=cal_tbl, cal_v=cal_v, cal_d=cal_d,
  slope_corrected=slope_corrected, sub_tbl=sub_tbl, ab=ab, dca_tbl=dca_tbl, pval=pval),
  file.path(out,"opt_results.rds"))
cat("优化分析完成。\n")
print(ladder)
