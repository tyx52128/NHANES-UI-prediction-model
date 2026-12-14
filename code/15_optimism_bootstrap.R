# 15_optimism_bootstrap.R —— 推导队列内部 bootstrap 乐观度校正 AUC(B=1000)
options(stringsAsFactors = FALSE); set.seed(20261205)
library(pROC)
proj <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
m6 <- readRDS(file.path(proj, "output/module6_fit.rds"))
cc <- m6$cc; fmla <- m6$fmla
apparent <- m6$auc_apparent

B <- 1000
opt <- numeric(B)
for (b in seq_len(B)) {
  idx <- sample(seq_len(nrow(cc)), replace = TRUE)
  fb <- glm(fmla, data = cc[idx, ], family = binomial())
  auc_s <- as.numeric(auc(roc(cc$ui_modsev[idx], fitted(fb), quiet = TRUE)))
  auc_o <- as.numeric(auc(roc(cc$ui_modsev, predict(fb, cc, type = "response"), quiet = TRUE)))
  opt[b] <- auc_s - auc_o
}
optimism <- mean(opt)
corrected <- apparent - optimism
cat(sprintf("Apparent AUC = %.3f\n", apparent))
cat(sprintf("Bootstrap optimism = %.4f\n", optimism))
cat(sprintf("Optimism-corrected AUC = %.3f\n", corrected))
saveRDS(list(apparent=apparent, optimism=optimism, corrected=corrected, B=B),
        file.path(proj, "output/module_optimism.rds"))
