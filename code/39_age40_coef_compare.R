# 39_age40_coef_compare.R —— 全样本主模型 vs >=40 受限模型系数稳定性对比
options(stringsAsFactors=FALSE)
proj <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
out  <- file.path(proj,"output")
m6 <- readRDS(file.path(out,"module6_fit.rds"))
cc <- m6$cc

fmla <- ui_modsev ~ RIDAGEYR + race + INDFMPIR + BMXBMI + hypertension +
        diabetes + stroke + depression_phq9

fit_all <- glm(fmla, data=cc, family=binomial())
cc40 <- cc[cc$RIDAGEYR>=40,]
fit_40 <- glm(fmla, data=cc40, family=binomial())

cmp <- function(fit, label) {
  s <- summary(fit)$coefficients
  data.frame(Model=label, Term=rownames(s),
             Est=s[,1], OR=exp(s[,1]),
             lo=exp(s[,1]-1.96*s[,2]), hi=exp(s[,1]+1.96*s[,2]),
             P=s[,4])
}
a <- cmp(fit_all, "Full CC"); b <- cmp(fit_40, "Restricted >=40")
res <- merge(a[,c("Term","OR","lo","hi","P")], b[,c("Term","OR","lo","hi","P")],
             by="Term", suffixes=c("_all","_40"))
write.csv(res, file.path(out,"opt_age40_coef_compare.csv"), row.names=FALSE)
cat("全样本 n=", nrow(cc), " 事件=", sum(cc$ui_modsev), "\n")
cat(">=40 n=", nrow(cc40), " 事件=", sum(cc40$ui_modsev), "\n\n")
print(res, digits=3)
