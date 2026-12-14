# 11_vif_check.R —— 主模型共线性 VIF 检查
proj <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
m6 <- readRDS(file.path(proj, "output/module6_fit.rds"))
cc <- m6$cc
X <- model.matrix(m6$fmla, data = cc)[, -1]

vif_col <- numeric(ncol(X)); names(vif_col) <- colnames(X)
for (i in seq_len(ncol(X))) {
  o <- lm(X[, i] ~ X[, -i])
  vif_col[i] <- 1 / (1 - summary(o)$r.squared)
}
res <- data.frame(Term = names(vif_col), VIF = round(vif_col, 2))
print(res, row.names = FALSE)

race_max <- max(vif_col[grepl("^race", names(vif_col))])
cat("\n种族组最大 VIF =", round(race_max, 2), "\n")
cat("全部 VIF <5:", all(vif_col < 5), "\n")
