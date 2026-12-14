proj <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
m6 <- readRDS(file.path(proj,"output/module6_fit.rds"))
f <- m6$fit
cb <- coef(f); ci <- exp(confint(f))
out <- data.frame(Term=names(cb), Beta=round(cb,4), OR=round(exp(cb),3),
  lo=round(ci[,1],3), hi=round(ci[,2],3), p=signif(coef(summary(f))[,4],3))
print(out)
write.csv(out, file.path(proj,"output/opt_model_coefficients.csv"), row.names=FALSE)
