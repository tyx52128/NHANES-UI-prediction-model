# =============================================================================
# 模块 9: 成图 Fig1 流程 / Fig2 列线图 / Fig3 校准 / Fig4 DCA
# 黑白兼容(形状+灰度), 矢量 PDF + 300 dpi PNG
# =============================================================================
options(stringsAsFactors = FALSE)
set.seed(20261205)
library(dplyr); library(ggplot2); library(rms); library(pROC)

proj   <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
outdir <- file.path(proj, "output"); figdir <- file.path(outdir, "figures")
dir.create(figdir, showWarnings = FALSE, recursive = TRUE)

dat <- readRDS(file.path(outdir, "merged_deriv_val.rds"))
dat$race <- factor(dat$RIDRETH1, levels = 1:5,
  labels = c("Mexican American", "Other Hispanic", "Non-Hispanic White",
             "Non-Hispanic Black", "Other/Multiracial"))
dat$race <- relevel(dat$race, ref = "Non-Hispanic White")
deriv <- dat %>% filter(cohort == "derivation")
val   <- dat %>% filter(cohort == "validation")

m6 <- readRDS(file.path(outdir, "module6_fit.rds"))
m7 <- readRDS(file.path(outdir, "module7_val.rds"))
cc  <- m6$cc; fit <- m6$fit
vcc <- m7$vcc; p_val <- m7$p_val; y_val <- m7$y_val
p_cc <- fitted(fit); y_cc <- cc$ui_modsev

# ---------- Fig 1 样本流程图 ----------
boxes <- data.frame(
  x = c(0.5, 0.5, 0.5, 0.5, 0.26, 0.74, 0.26, 0.74),
  w = c(0.28, 0.28, 0.28, 0.28, 0.22, 0.22, 0.22, 0.22),
  y = c(7, 6, 5, 4, 3, 3, 2, 2),
  label = c(
    "NHANES 2007–2018 total sample  n = 59,842",
    "Men  n = 29,629 (excluded females 30,213)",
    "Men aged ≥20 y  n = 16,863 (excluded <20 y 12,766)",
    "MEC examined (with exam weight)  n = 16,180 (excluded 683)",
    "Derivation 2007–2012\nn = 8,346 (moderate-severe UI 467)",
    "Validation 2013–2018\nn = 7,834 (moderate-severe UI 610)",
    "Derivation complete cases\nn = 6,759 (events 398)",
    "Validation complete cases\nn = 6,388 (events 510)"))
arrows <- data.frame(
  x0 = c(0.5,0.5,0.5, 0.40,0.60, 0.26,0.74),
  y0 = c(6.6,5.6,4.6, 3.6,3.6, 2.6,2.6),
  x1 = c(0.5,0.5,0.5, 0.26,0.74, 0.26,0.74),
  y1 = c(6.4,5.4,4.4, 3.4,3.4, 2.4,2.4))
p1 <- ggplot(boxes, aes(x, y)) +
  geom_rect(aes(xmin=x-w, xmax=x+w, ymin=y-0.32, ymax=y+0.32),
            fill="grey92", colour="grey30", linewidth=0.4) +
  geom_text(aes(label=label), size=2.8, lineheight=1.15) +
  geom_segment(data=arrows, aes(x=x0,y=y0,xend=x1,yend=y1),
               arrow=arrow(length=unit(0.12,"cm")), colour="grey30", linewidth=0.4) +
  xlim(0,1) + ylim(1.4,7.4) + theme_void()
ggsave(file.path(figdir,"Fig1_flow.pdf"), p1, width=7, height=8)
ggsave(file.path(figdir,"Fig1_flow.png"), p1, width=7, height=8, dpi=600)

# ---------- Fig 2 列线图 ----------
model_vars <- c("RIDAGEYR", "race", "INDFMPIR", "BMXBMI",
                "hypertension", "diabetes", "stroke", "depression_phq9")
cc_slim <- cc[, c("ui_modsev", model_vars)]
levels(cc_slim$race) <- c("MA", "OH", "NHW", "NHB", "Other")
label(cc_slim$RIDAGEYR)       <- "Age (years)"
label(cc_slim$race)           <- "Race/Ethnicity"
label(cc_slim$INDFMPIR)       <- "PIR"
label(cc_slim$BMXBMI)         <- "BMI (kg/m²)"
label(cc_slim$hypertension)   <- "Hypertension"
label(cc_slim$diabetes)       <- "Diabetes"
label(cc_slim$stroke)         <- "Stroke"
label(cc_slim$depression_phq9) <- "Depression (PHQ-9≥10)"
dd <- datadist(cc_slim); options(datadist="dd")
lrm_fit <- lrm(ui_modsev ~ RIDAGEYR + race + INDFMPIR + BMXBMI +
                 hypertension + diabetes + stroke + depression_phq9,
               data=cc_slim, x=TRUE, y=TRUE)
# Fig. 2 nomogram is rendered by code/42_fig2_nomogram_ggplot.R (ggplot version,
# categorical labels fixed); do not regenerate the native rms plot here.

# ---------- Fig 3 校准曲线 ----------
calib <- function(y, p, label) {
  dec <- cut(p, breaks=quantile(p, probs=seq(0,1,0.1)), include.lowest=TRUE)
  a <- aggregate(cbind(y,p), list(dec), mean)
  data.frame(cohort=label, pred=a$p, obs=a$y)
}
cal_der <- calib(y_cc, p_cc, "Derivation")
cal_val <- calib(y_val, p_val, "Validation")
cal_all <- rbind(cal_der, cal_val)
p3 <- ggplot(cal_all, aes(pred, obs, shape=cohort, linetype=cohort)) +
  geom_abline(intercept=0, slope=1, colour="grey50", linewidth=0.4) +
  geom_smooth(aes(group=cohort), se=FALSE, linewidth=0.5, colour="grey30") +
  geom_point(size=2) +
  coord_cartesian(xlim=c(0,0.35), ylim=c(0,0.35)) +
  labs(x="Predicted probability", y="Observed proportion", shape=NULL, linetype=NULL) +
  theme_bw(base_size=11)
ggsave(file.path(figdir,"Fig3_calibration.pdf"), p3, width=6, height=5.5)
ggsave(file.path(figdir,"Fig3_calibration.png"), p3, width=6, height=5.5, dpi=600)

# ---------- Fig 4 DCA 决策曲线 ----------
dca_nb <- function(y, p, th) {
  P <- length(y); prev <- mean(y)
  nb <- sapply(th, function(pt) {
    hi <- p >= pt; TP <- sum(hi & y==1); FP <- sum(hi & y==0)
    TP/P - (pt/(1-pt))*FP/P })
  data.frame(threshold=th, nb=nb, all=prev-(th/(1-th))*(1-prev), none=0)
}
th <- seq(0.01, 0.30, by=0.01)
d_der <- dca_nb(y_cc, p_cc, th); d_der$cohort <- "Derivation"
d_val <- dca_nb(y_val, p_val, th); d_val$cohort <- "Validation"
d_all <- rbind(d_der, d_val)
p4 <- ggplot(d_all, aes(threshold, nb, linetype=cohort, shape=cohort)) +
  annotate("rect", xmin=0.06, xmax=0.20, ymin=-Inf, ymax=Inf, fill="grey95", alpha=0.6) +
  geom_line(linewidth=0.5) +
  geom_line(aes(y=all, colour="Treat all"), linewidth=0.4, linetype="dashed") +
  geom_line(aes(y=none, colour="Treat none"), linewidth=0.4) +
  geom_vline(xintercept=c(0.06,0.20), colour="grey60", linewidth=0.3, linetype="dotted") +
  annotate("text", x=0.13, y=0.112, label="Clinically relevant range 6–20%", size=2.8) +
  labs(x="Threshold probability", y="Net benefit", linetype=NULL, shape=NULL, colour=NULL) +
  coord_cartesian(ylim=c(-0.05,0.12)) + theme_bw(base_size=11)
ggsave(file.path(figdir,"Fig4_DCA.pdf"), p4, width=6, height=5.5)
ggsave(file.path(figdir,"Fig4_DCA.png"), p4, width=6, height=5.5, dpi=600)

cat("图件已输出至:", figdir, "\n")
print(list.files(figdir))
