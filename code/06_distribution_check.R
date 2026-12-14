# 06_distribution_check.R —— 数据一致性复核 + 连续变量分布(决定均值SD/中位数IQR)
library(dplyr)
dat <- readRDS("C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat/output/merged_deriv_val.rds")

cat("== 一致性复核 ==\n")
cat("总行数:", nrow(dat), " 唯一SEQN:", length(unique(dat$SEQN)), "\n")
for (cc in c("derivation","validation")) {
  d <- dat %>% filter(cohort == cc)
  cat(sprintf("%s: n=%d  modsev=%d ge8=%d  outcome_miss=%d  weighted_prev=%.4f\n",
      cc, nrow(d), sum(d$ui_modsev==1,na.rm=T), sum(d$ui_ge8==1,na.rm=T),
      sum(is.na(d$ui_modsev)),
      sum(d$WTMEC2YR*d$ui_modsev,na.rm=T)/sum(d$WTMEC2YR[!is.na(d$ui_modsev)])))
}

cat("\n== 连续变量分布(推导队列) ==\n")
dd <- dat %>% filter(cohort == "derivation")
cont <- c(RIDAGEYR="Age", INDFMPIR="PIR", BMXBMI="BMI", KIQ480="Nocturia")
for (v in names(cont)) {
  x <- dd[[v]]; x <- x[!is.na(x)]
  sk <- mean((x-mean(x))^3)/sd(x)^3
  cat(sprintf("\n[%s] n=%d  mean=%.2f sd=%.2f  median=%.2f IQR=[%.2f, %.2f]  skew=%.2f  min=%.1f max=%.1f\n",
      cont[v], length(x), mean(x), sd(x), median(x), quantile(x,.25), quantile(x,.75), sk, min(x), max(x)))
}

cat("\n== 分类变量层级完整性 ==\n")
cat("race levels:", paste(levels(factor(dat$RIDRETH1)), collapse=","), "\n")
for (b in c("hypertension","diabetes","stroke","depression_phq9")) {
  tb <- table(dat[[b]], useNA="ifany")
  cat(b, ":", paste(names(tb), as.integer(tb), collapse=" "), " | ")
}
cat("\n")
