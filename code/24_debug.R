library(dplyr); library(pROC)
proj <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
dat <- readRDS(file.path(proj,"output/merged_deriv_val.rds"))
dat$race <- factor(dat$RIDRETH1, levels=1:5,
  labels=c("Mexican American","Other Hispanic","Non-Hispanic White",
           "Non-Hispanic Black","Other/Multiracial"))
dat$race <- relevel(dat$race, ref="Non-Hispanic White")
deriv <- dat %>% filter(cohort=="derivation"); val <- dat %>% filter(cohort=="validation")
mv <- c("RIDAGEYR","race","INDFMPIR","BMXBMI","hypertension","diabetes","stroke","depression_phq9")
cc <- deriv[complete.cases(deriv[,c(mv,"ui_modsev")]),]
vcc <- val[complete.cases(val[,c(mv,"ui_modsev")]),]
fa <- glm(ui_modsev ~ RIDAGEYR, data=cc, family=binomial())
auc_d <- as.numeric(auc(roc(cc$ui_modsev, fitted(fa), quiet=TRUE)))
pv <- plogis(predict(fa, vcc, type="link"))
auc_v <- as.numeric(auc(roc(vcc$ui_modsev, pv, quiet=TRUE)))
cat("deriv AUC=", auc_d, " val AUC=", auc_v, "\n")
cat("class fitted:", class(fitted(fa)), " length", length(fitted(fa)), "\n")
