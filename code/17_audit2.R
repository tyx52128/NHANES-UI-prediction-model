options(stringsAsFactors = FALSE)
library(dplyr); library(survival); library(ResourceSelection)
proj <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
dat <- readRDS(file.path(proj,"output/merged_deriv_val.rds"))
dat$race <- factor(dat$RIDRETH1, levels=1:5,
  labels=c("Mexican American","Other Hispanic","Non-Hispanic White",
           "Non-Hispanic Black","Other/Multiracial"))
dat$race <- relevel(dat$race, ref="Non-Hispanic White")
deriv <- dat %>% filter(cohort=="derivation")
mv <- c("RIDAGEYR","race","INDFMPIR","BMXBMI","hypertension","diabetes","stroke","depression_phq9")
cc <- deriv[complete.cases(deriv[,c(mv,"ui_modsev")]),]
fit <- glm(as.formula(paste("ui_modsev ~",paste(mv,collapse=" + "))), data=cc, family=binomial())
lp <- predict(fit); y <- cc$ui_modsev; p <- fitted(fit)
cal <- glm(y ~ lp, family=binomial())
cat("表观校准截距=", round(coef(cal)[1],4), " 斜率=", round(coef(cal)[2],4), "\n")
cat("表观 Brier=", round(mean((p-y)^2),4), "\n")
hl <- hoslem.test(y, p, g=10)
cat("HL chi2=", round(hl$statistic,3), " p=", signif(hl$p.value,4), "\n")

# 替代映射 CC 事件数
alt <- deriv
alt$freq <- NA; alt$vol <- NA
alt$freq[alt$KIQ005 %in% c(2,3,4,5)] <- match(alt$KIQ005[alt$KIQ005%in%c(2,3,4,5)], c(2,3,4,5))-1
alt$vol[alt$KIQ010 %in% c(1,2,3)] <- alt$KIQ010[alt$KIQ010%in%c(1,2,3)]
# code5 并入次高档: 主映射 5->4; 替代 5->3
alt$freq[alt$KIQ005==5] <- 3
alt$isi <- alt$freq*alt$vol
alt$altsev <- as.integer(alt$isi>=3)
cat("替代映射全队列事件=", sum(alt$altsev==1,na.rm=TRUE), "\n")
cc2 <- alt[complete.cases(alt[,c(mv,"altsev")]),]
cat("替代映射 CC n=", nrow(cc2), " 事件=", sum(cc2$altsev==1,na.rm=TRUE), "\n")
g8 <- deriv[complete.cases(deriv[,c(mv,"ui_ge8")]),]
cat("ISI>=8 CC n=", nrow(g8), " 事件=", sum(g8$ui_ge8==1), "\n")
