proj <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
m6 <- readRDS(file.path(proj,"output/module6_fit.rds"))
r <- m6$fit_rcs
print(r$formula)
cat("coef names:\n"); print(names(coef(r)))
# 预测样例
nd <- data.frame(RIDAGEYR=seq(20,80,5), race=factor("Non-Hispanic White",levels=levels(m6$cc$race)),
  INDFMPIR=2, BMXBMI=27, hypertension=0, diabetes=0, stroke=0, depression_phq9=0)
print(predict(r, nd, type="lp"))
