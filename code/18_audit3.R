options(stringsAsFactors=FALSE)
proj <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
m6 <- readRDS(file.path(proj,"output/module6_fit.rds"))
m8 <- readRDS(file.path(proj,"output/module8_sens.rds"))
# 表观校准全精度
fit <- m6$fit
lp <- predict(fit); y <- m6$cc$ui_modsev
cal <- glm(y ~ lp, family=binomial())
cat("表观截距(全精度)=", coef(cal)[1], " 斜率=", coef(cal)[2], "\n")
# 替代映射 CC 规模
cat("替代映射 CC n=", nrow(m8$fit3$model), " 事件=", sum(m8$fit3$model[[1]]==1), "\n")
cat("替代结局 ge8 CC n=", nrow(m8$fit_g8$model), " 事件=", sum(m8$fit_g8$model[[1]]==1), "\n")
# 剔除 code3
cat("剔code3 CC n=", nrow(m8$fit2$model), " 事件=", sum(m8$fit2$model[[1]]==1), "\n")
print(m8$or3)
