# =============================================================================
# 29_third_round.R —— 第三轮意见落地: 年龄分层校准 / ≥40敏感性 / NRI-IDI CI / 评分卡 / RCS年龄曲线
# =============================================================================
options(stringsAsFactors=FALSE); set.seed(20261205)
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
fml <- as.formula(paste("ui_modsev ~", paste(mv,collapse=" + ")))
fit <- glm(fml, data=cc, family=binomial())
p_cc <- fitted(fit); p_val <- plogis(predict(fit, vcc, type="link"))

# ---------- A. 年龄分层校准(<40 / >=40), 验证集为主 ----------
auc_safe <- function(y,p) if(sum(y)>=20) round(as.numeric(auc(roc(y,p,quiet=TRUE))),3) else NA
strat <- function(d, p, y) {
  grp <- ifelse(d$RIDAGEYR<40, "<40", ">=40")
  do.call(rbind, lapply(c("<40",">=40"), function(g){
    ii <- which(grp==g); yy <- y[ii]; pp <- p[ii]
    sl <- coef(glm(yy ~ qlogis(pp), family=binomial()))
    data.frame(Group=g, n=length(ii), Events=sum(yy), AUC=auc_safe(yy,pp),
      Slope=round(sl[2],3), Intercept=round(sl[1],3), OE=round(mean(yy)/mean(pp),2),
      Brier=round(mean((pp-yy)^2),4))
  }))
}
cal_strat_val <- strat(vcc, p_val, yv)
cal_strat_der <- strat(cc, p_cc, ycc)
write.csv(cal_strat_val, file.path(out,"opt_ageband_calibration_val.csv"), row.names=FALSE)

# ---------- B. >=40 受限敏感性模型 ----------
cc40 <- cc[cc$RIDAGEYR>=40,]; vcc40 <- vcc[vcc$RIDAGEYR>=40,]
fit40 <- glm(fml, data=cc40, family=binomial())
p40 <- plogis(predict(fit40, vcc40, type="link"))
g40 <- glm(vcc40$ui_modsev ~ qlogis(p40), family=binomial())
sens40 <- data.frame(
  Model="Restricted >=40 sensitivity", n_deriv=nrow(cc40), events_deriv=sum(cc40$ui_modsev),
  n_val=nrow(vcc40), events_val=sum(vcc40$ui_modsev),
  AUC_val=round(as.numeric(auc(roc(vcc40$ui_modsev,p40,quiet=TRUE))),3),
  Slope=round(coef(g40)[2],3), Intercept=round(coef(g40)[1],3),
  OE=round(mean(vcc40$ui_modsev)/mean(p40),2), Brier=round(mean((p40-vcc40$ui_modsev)^2),4))
write.csv(sens40, file.path(out,"opt_sensitivity_age40.csv"), row.names=FALSE)

# ---------- C. NRI / IDI  bootstrap 95%CI ----------
idi_nri <- function(p0,p1,y){
  ev<-y==1; ct<-y==0
  idis <- mean(p1[ev]-p0[ev]) - mean(p1[ct]-p0[ct])
  up_ev<-mean(p1[ev]>p0[ev]); dn_ev<-mean(p1[ev]<p0[ev])
  up_ct<-mean(p1[ct]>p0[ct]); dn_ct<-mean(p1[ct]<p0[ct])
  c(IDI=idis, NRI=(up_ev-dn_ev)+(dn_ct-up_ct), up_event=up_ev, down_event=dn_ev,
    up_control=up_ct, down_control=dn_ct)
}
boot_ci <- function(p0,p1,y,B=500){
  n<-length(y); mat<-matrix(NA,B,6)
  for(b in seq_len(B)){ idx<-sample(n,n,TRUE); mat[b,]<-idi_nri(p0[idx],p1[idx],y[idx]) }
  pt <- idi_nri(p0,p1,y)
  ci <- t(apply(mat,2,quantile,c(.025,.975)))
  data.frame(Metric=c("IDI","NRI","up_event","down_event","up_control","down_control"),
    Point=round(pt,3), CI_lo=round(ci[,1],3), CI_hi=round(ci[,2],3))
}
# 用固定模型预测: 全模型 vs 仅年龄; P2 vs 全模型
fit0 <- glm(ui_modsev~RIDAGEYR, data=cc, family=binomial())
p0_val <- plogis(predict(fit0,vcc,type="link"))
fitP2 <- glm(ui_modsev~RIDAGEYR+race+BMXBMI+depression_phq9, data=cc, family=binomial())
pP2_val <- plogis(predict(fitP2,vcc,type="link"))
nri_m3_age <- boot_ci(p0_val, p_val, yv)
nri_p2_m3  <- boot_ci(p_val, pP2_val, yv)
nri_m3_age$Comparison <- "Full vs Age-only"; nri_p2_m3$Comparison <- "P2 vs Full"
write.csv(rbind(nri_m3_age,nri_p2_m3), file.path(out,"opt_nri_idi_ci.csv"), row.names=FALSE)

# ---------- D. 极简评分卡(全模型系数) ----------
cb <- coef(fit)
# 点尺度: 以年龄每10岁 beta 为参照, 取整数点
pt_scale <- 0.05
score_card <- data.frame(
  Predictor=c("Age (per 10 y)","BMI (per 5 kg/m2)","Non-Hispanic Black","Mexican American",
    "Other Hispanic","Other/Multiracial","Hypertension","Diabetes","Stroke","Depression (PHQ-9>=10)"),
  Beta=c(cb["RIDAGEYR"]*10, cb["BMXBMI"]*5, cb["raceNon-Hispanic Black"], cb["raceMexican American"],
    cb["raceOther Hispanic"], cb["raceOther/Multiracial"], cb["hypertension"], cb["diabetes"],
    cb["stroke"], cb["depression_phq9"]),
  OR=exp(c(cb["RIDAGEYR"]*10, cb["BMXBMI"]*5, cb["raceNon-Hispanic Black"], cb["raceMexican American"],
    cb["raceOther Hispanic"], cb["raceOther/Multiracial"], cb["hypertension"], cb["diabetes"],
    cb["stroke"], cb["depression_phq9"])))
score_card$Points <- round(score_card$Beta/pt_scale)
write.csv(score_card, file.path(out,"opt_score_card.csv"), row.names=FALSE)

# 总分-概率查表(推导分布)
score <- predict(fit, cc, type="link")
band <- cut(score, breaks=quantile(score, seq(0,1,0.2)), include.lowest=TRUE)
lookup <- do.call(rbind, lapply(levels(band), function(b){
  ii<-which(band==b); data.frame(Score_band=as.character(b), n=length(ii),
    Observed_pct=round(100*mean(ycc[ii]),1), Predicted_pct=round(100*mean(p_cc[ii]),1))
}))
write.csv(lookup, file.path(out,"opt_score_lookup.csv"), row.names=FALSE)

cat("第三轮分析完成。\n")
print(sens40)
print(cal_strat_val)
