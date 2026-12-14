library(dplyr)
proj <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
dat <- readRDS(file.path(proj,"output/merged_deriv_val.rds"))
dat$race <- factor(dat$RIDRETH1, levels=1:5,
  labels=c("Mexican American","Other Hispanic","Non-Hispanic White",
           "Non-Hispanic Black","Other/Multiracial"))
dat$race <- relevel(dat$race, ref="Non-Hispanic White")
deriv <- dat %>% dplyr::filter(cohort=="derivation")
mv <- c("RIDAGEYR","race","INDFMPIR","BMXBMI","hypertension","diabetes","stroke","depression_phq9")
cc <- deriv[complete.cases(deriv[,c(mv,"ui_modsev")]),]
fml <- ui_modsev ~ RIDAGEYR + race + INDFMPIR + BMXBMI + hypertension + diabetes + stroke + depression_phq9
set.seed(1); idx <- sample(seq_len(nrow(cc)), replace=TRUE)
fb <- glm(fml, data=cc[idx,], family=binomial())
cat("boot fit OK\n")
str(colnames(cc)[1:5])
p <- predict(fb, cc, type="link")
cat("predict OK length", length(p), "\n")
