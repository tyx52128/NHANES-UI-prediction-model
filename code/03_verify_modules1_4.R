# 模块1-4 结果独立核对: 完整性 / 缺失 / 加权患病率交叉验证 / 编码分布
library(dplyr)
dat <- readRDS("C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat/output/merged_deriv_val.rds")

cat("== 维度 ==\n"); cat("行数:", nrow(dat), " 唯一SEQN:", length(unique(dat$SEQN)), "\n")
cat("重复SEQN:", any(duplicated(dat$SEQN)), "\n")

need <- c("SEQN","cycle","cohort","RIDAGEYR","RIAGENDR","RIDRETH1","INDFMPIR","BMXBMI",
          "BPQ020","DIQ010","MCQ160F","DPQ010","DPQ090","KIQ005","KIQ010",
          "WTMEC2YR","SDMVPSU","SDMVSTRA","isi","ui_modsev","ui_ge8","ui_ord",
          "hypertension","diabetes","stroke","phq9_sum","depression_phq9")
miss <- setdiff(need, names(dat))
cat("缺失列:", if(length(miss)==0) "无" else paste(miss, collapse=", "), "\n")

cat("\n== 分队列缺失与事件 ==\n")
tab <- dat %>% group_by(cohort) %>% summarise(
  n=n(), outcome_miss=sum(is.na(ui_modsev)),
  modsev=sum(ui_modsev==1,na.rm=T), ge8=sum(ui_ge8==1,na.rm=T),
  bmi_miss=sum(is.na(BMXBMI)), pir_miss=sum(is.na(INDFMPIR)),
  dep_miss=sum(is.na(depression_phq9)), .groups="drop")
print(as.data.frame(tab), row.names=FALSE)

cat("\n== 二分类协变量取值(0/1/NA) ==\n")
for (v in c("hypertension","diabetes","stroke","depression_phq9")) {
  tb <- table(factor(dat[[v]], levels=c(0,1)), useNA="ifany")
  cat(v, ":", paste(names(tb), as.integer(tb), collapse=" "), "\n")
}

cat("\n== 原始编码分布核对 ==\n")
cat("DIQ010(糖尿病, 1=是 2=否 3=临界/前期):\n"); print(table(dat$DIQ010, useNA="ifany"))
cat("BPQ020(高血压):\n"); print(table(dat$BPQ020, useNA="ifany"))
cat("MCQ160F(卒中):\n"); print(table(dat$MCQ160F, useNA="ifany"))
cat("KIQ005(频率):\n"); print(table(dat$KIQ005, useNA="ifany"))
cat("KIQ010(尿量):\n"); print(table(dat$KIQ010, useNA="ifany"))

cat("\n== PHQ-9 总分(清洗后) ==\n")
cat("范围:", min(dat$phq9_sum,na.rm=T), "–", max(dat$phq9_sum,na.rm=T),
    " 中位数:", median(dat$phq9_sum,na.rm=T),
    " 抑郁(>=10):", sum(dat$depression_phq9==1,na.rm=T), "\n")

cat("\n== ISI 取值(应为 0,1,2,3,4,6,8,9,12) ==\n")
print(table(dat$isi, useNA="ifany"))

cat("\n== 手工加权患病率 vs 设计加权 ==\n")
manual <- function(d,y){ w<-d$WTMEC2YR; ok<-!is.na(d[[y]]);
  sum(w[ok]*d[[y]][ok])/sum(w[ok]) }
for (cc in c("derivation","validation")) {
  dd <- dat %>% filter(cohort==cc)
  cat(cc, " 手工加权 modsev=", round(manual(dd,"ui_modsev")*100,2),
      "%  未加权(完整病例)=", round(mean(dd$ui_modsev,na.rm=T)*100,2), "%\n")
}

cat("\n== 权重/设计变量 ==\n")
cat("WTMEC2YR NA:", sum(is.na(dat$WTMEC2YR)), " <=0:", sum(dat$WTMEC2YR<=0), "\n")
cat("SDMVSTRA 层数:", length(unique(dat$SDMVSTRA)),
    " SDMVPSU 取值:", paste(unique(dat$SDMVPSU), collapse=","), "\n")

cat("\n== 年龄/性别核验 ==\n")
cat("年龄范围:", min(dat$RIDAGEYR), "–", max(dat$RIDAGEYR),
    " 女性残留:", sum(dat$RIAGENDR==2, na.rm=T), "\n")
