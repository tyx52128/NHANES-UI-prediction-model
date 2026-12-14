# 16_audit_check.R —— 独立复算审计: RDS 原始数据 vs 已导出表/图数值
options(stringsAsFactors = FALSE)
library(dplyr); library(survey); library(pROC)
proj <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
dat <- readRDS(file.path(proj, "output/merged_deriv_val.rds"))
dat$wt <- dat$WTMEC2YR/3
dat$race <- factor(dat$RIDRETH1, levels=1:5,
  labels=c("Mexican American","Other Hispanic","Non-Hispanic White",
           "Non-Hispanic Black","Other/Multiracial"))
dat$race <- relevel(dat$race, ref="Non-Hispanic White")

pass <- function(name, cond, detail="") cat0(sprintf("[%s] %s %s\n", ifelse(cond,"PASS","FAIL"), name, detail))
con <- file(file.path(proj,"output/audit_report.txt"), open="wt", encoding="UTF-8")
cat0 <- function(...) cat(..., file=con, append=TRUE)

# 1. 基础完整性
pass("行数=16180", nrow(dat)==16180, paste0("n=",nrow(dat)))
pass("SEQN 唯一", !any(duplicated(dat$SEQN)))
pass("女性残留=0", sum(dat$RIAGENDR==2,na.rm=TRUE)==0)
pass("年龄 20-80", min(dat$RIDAGEYR)>=20 & max(dat$RIDAGEYR)==80)

deriv <- dat %>% filter(cohort=="derivation"); val <- dat %>% filter(cohort=="validation")
pass("推导 n=8346", nrow(deriv)==8346, paste0(nrow(deriv)))
pass("验证 n=7834", nrow(val)==7834, paste0(nrow(val)))
pass("推导 modsev=467", sum(deriv$ui_modsev==1,na.rm=T)==467)
pass("验证 modsev=610", sum(val$ui_modsev==1,na.rm=T)==610)
pass("推导 ge8=114", sum(deriv$ui_ge8==1,na.rm=T)==114)
pass("验证 ge8=152", sum(val$ui_ge8==1,na.rm=T)==152)

# 加权患病率
prev <- function(d){ des<-svydesign(ids=~SDMVPSU,strata=~SDMVSTRA,nest=TRUE,weights=~wt,data=d);
  coef(svymean(~ui_modsev,des,na.rm=TRUE)) }
cat0(sprintf("加权患病率 推导=%.4f 验证=%.4f\n", prev(deriv), prev(val)))
pass("推导患病率 4.46%", abs(prev(deriv)-0.0446)<0.0005)
pass("验证患病率 6.32%", abs(prev(val)-0.0632)<0.0005)

# 2. 缺失
cat0(sprintf("缺失 推导: 结局%d BMI%d PIR%d PHQ%d 夜尿%d\n",
  sum(is.na(deriv$ui_modsev)), sum(is.na(deriv$BMXBMI)), sum(is.na(deriv$INDFMPIR)),
  sum(is.na(deriv$depression_phq9)), sum(is.na(deriv$KIQ480))))
cat0(sprintf("缺失 验证: 结局%d BMI%d PIR%d PHQ%d 夜尿%d\n",
  sum(is.na(val$ui_modsev)), sum(is.na(val$BMXBMI)), sum(is.na(val$INDFMPIR)),
  sum(is.na(val$depression_phq9)), sum(is.na(val$KIQ480))))

# 3. 重算 CC 主模型
mv <- c("RIDAGEYR","race","INDFMPIR","BMXBMI","hypertension","diabetes","stroke","depression_phq9")
cc <- deriv[complete.cases(deriv[,c(mv,"ui_modsev")]),]
fit <- glm(as.formula(paste("ui_modsev ~",paste(mv,collapse=" + "))), data=cc, family=binomial())
or <- exp(coef(fit)); ci <- exp(confint(fit))
cat0(sprintf("\nCC n=%d 事件=%d\n", nrow(cc), sum(cc$ui_modsev==1)))
cat0(sprintf("重算 OR: 年龄 %.3f 黑人 %.3f BMI %.3f 抑郁 %.3f 糖尿病 %.3f 卒中 %.3f\n",
  or["RIDAGEYR"], or["raceNon-Hispanic Black"], or["BMXBMI"],
  or["depression_phq9"], or["diabetes"], or["stroke"]))
pass("CC n=6759", nrow(cc)==6759)
pass("CC 事件=398", sum(cc$ui_modsev==1)==398)
pass("年龄 OR≈1.067", abs(or["RIDAGEYR"]-1.067)<0.005)
pass("黑人 OR≈1.733", abs(or["raceNon-Hispanic Black"]-1.733)<0.01)
pass("BMI OR≈1.036", abs(or["BMXBMI"]-1.036)<0.005)
pass("抑郁 OR≈4.225", abs(or["depression_phq9"]-4.225)<0.02)
auc_d <- as.numeric(auc(roc(cc$ui_modsev, fitted(fit), quiet=TRUE)))
cat0(sprintf("推导表观 AUC=%.3f\n", auc_d))
pass("推导 AUC≈0.806", abs(auc_d-0.806)<0.005)

# 4. 冻结方程验证队列
vcc <- val[complete.cases(val[,c(mv,"ui_modsev")]),]
Xv <- model.matrix(as.formula(paste("ui_modsev ~",paste(mv,collapse=" + "))), data=vcc)
Xv <- Xv[, names(coef(fit)), drop=FALSE]
lp <- as.numeric(Xv %*% coef(fit)); pv <- plogis(lp); yv <- vcc$ui_modsev
auc_v <- as.numeric(auc(roc(yv,pv,quiet=TRUE)))
brier_v <- mean((pv-yv)^2)
cal <- glm(yv ~ lp, family=binomial())
cat0(sprintf("\n验证 CC n=%d 事件=%d AUC=%.3f Brier=%.4f 斜率=%.3f 截距=%.3f\n",
  nrow(vcc), sum(yv==1), auc_v, brier_v, coef(cal)[2], coef(cal)[1]))
pass("验证 CC n=6388", nrow(vcc)==6388)
pass("验证事件=510", sum(yv==1)==510)
pass("验证 AUC≈0.803", abs(auc_v-0.803)<0.005)
pass("验证 Brier≈0.0666", abs(brier_v-0.0666)<0.0005)
pass("校准斜率≈0.963", abs(coef(cal)[2]-0.963)<0.02)
pass("校准截距≈0.218", abs(coef(cal)[1]-0.218)<0.03)

# 5. Table1 加权中位数交叉核对
wq <- function(x,w,q){ok<-!is.na(x)&!is.na(w);o<-order(x[ok]);xx<-x[ok][o];ww<-w[ok][o];
  cw<-cumsum(ww)/sum(ww);xx[which(cw>=q)[1]]}
cat0(sprintf("\nTable1 加权中位数: 推导 BMI %.1f 夜尿 %.1f; 验证 BMI %.1f 夜尿 %.1f\n",
  wq(deriv$BMXBMI,deriv$wt,.5), wq(deriv$KIQ480,deriv$wt,.5),
  wq(val$BMXBMI,val$wt,.5), wq(val$KIQ480,val$wt,.5)))
pass("推导 BMI 中位≈27.8", abs(wq(deriv$BMXBMI,deriv$wt,.5)-27.8)<0.1)
pass("验证 BMI 中位≈28.3", abs(wq(val$BMXBMI,val$wt,.5)-28.3)<0.1)

close(con)
cat("审计完成: output/audit_report.txt\n")
