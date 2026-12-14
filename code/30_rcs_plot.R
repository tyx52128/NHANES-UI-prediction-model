# 30_rcs_plot.R —— 年龄限制性立方样条(RCS) OR 曲线, 参照 40 岁
# 预计算 rcspline 基 + glm 拟合; 手工 X 矩阵投影预测, 避开 terms 环境查找
options(stringsAsFactors=FALSE)
library(rms); library(ggplot2)
proj <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
out  <- file.path(proj,"output"); figdir <- file.path(out,"figures")
m6 <- readRDS(file.path(out,"module6_fit.rds"))
slim <- m6$cc[, c("ui_modsev","RIDAGEYR","race","INDFMPIR","BMXBMI",
                  "hypertension","diabetes","stroke","depression_phq9")]

knotq <- quantile(slim$RIDAGEYR, c(0.05,0.35,0.65,0.95))
bt <- rcspline.eval(slim$RIDAGEYR, knots=knotq, inclx=FALSE)
colnames(bt) <- paste0("age_rcs", 1:ncol(bt))
dat <- cbind(slim, as.data.frame(bt))

fit_lin <- glm(ui_modsev ~ RIDAGEYR + race + INDFMPIR + BMXBMI + hypertension +
               diabetes + stroke + depression_phq9, data=slim, family=binomial())
fit_rcs <- glm(ui_modsev ~ RIDAGEYR + race + INDFMPIR + BMXBMI + hypertension +
               diabetes + stroke + depression_phq9 + age_rcs1 + age_rcs2,
               data=dat, family=binomial())
lr_dev <- fit_lin$deviance - fit_rcs$deviance
p_lr <- pchisq(lr_dev, df=2, lower.tail=FALSE)
cat(sprintf("RCS 非线性 LR 检验 χ²=%.3f df=2 P=%.3f\n", lr_dev, p_lr))

# 手工投影
beta <- coef(fit_rcs); V <- vcov(fit_rcs)
Xtrain <- model.matrix(fit_rcs, dat)
stopifnot(ncol(Xtrain)==length(beta))

mk_X <- function(age) {
  d <- data.frame(RIDAGEYR=age,
                  race=factor("Non-Hispanic White", levels=levels(slim$race)),
                  INDFMPIR=mean(slim$INDFMPIR, na.rm=TRUE),
                  BMXBMI=mean(slim$BMXBMI, na.rm=TRUE),
                  hypertension=0, diabetes=0, stroke=0, depression_phq9=0)
  bn <- rcspline.eval(age, knots=knotq, inclx=FALSE)
  colnames(bn) <- paste0("age_rcs", 1:ncol(bn))
  d <- cbind(d, as.data.frame(bn))
  model.matrix(~ RIDAGEYR + race + INDFMPIR + BMXBMI + hypertension +
               diabetes + stroke + depression_phq9 + age_rcs1 + age_rcs2, data=d)
}
grid_age <- seq(20,80,by=1)
Xg <- mk_X(grid_age); X40 <- mk_X(40)
eta <- as.numeric(Xg %*% beta); eta40 <- as.numeric(X40 %*% beta)
se <- sqrt(pmax(0, diag(Xg %*% V %*% t(Xg))))
d <- data.frame(age=grid_age,
                OR=exp(eta-eta40),
                lo=exp(eta-eta40-1.96*se),
                hi=exp(eta-eta40+1.96*se))

p <- ggplot(d, aes(age, OR)) +
  geom_hline(yintercept=1, colour="grey50", linewidth=0.4) +
  geom_ribbon(aes(ymin=lo, ymax=hi), fill="grey85", alpha=0.7) +
  geom_line(linewidth=0.6, colour="grey20") +
  annotate("text", x=22, y=9.5, hjust=0, size=2.8,
           label=sprintf("P for nonlinearity = %.2f (non-significant)", p_lr)) +
  labs(x="Age (years)", y="Odds ratio (reference: age 40)") +
  theme_bw(base_size=11, base_family="sans")
ggsave(file.path(figdir,"Fig5_age_RCS.pdf"), p, width=6.5, height=5, device=cairo_pdf)
ggsave(file.path(figdir,"Fig5_age_RCS.png"), p, width=6.5, height=5, dpi=600)
cat("RCS 曲线已输出。\n")
