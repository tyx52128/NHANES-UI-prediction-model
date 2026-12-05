# =============================================================================
# 模块 11(追加): 2017-March 2020 预疫情池 冻结方程 holdout 评估
# 同源加强型时间验证; 不重拟合 / 不重选变量 / 不重校准
# 数据: D:/date/Development and temporal validation/2017-March2020/P_*.xpt
# 输出: output/holdout_prepandemic.rds, output/holdout_report.txt,
#       output/holdout_performance.csv
# =============================================================================
options(stringsAsFactors = FALSE)
set.seed(20261205)
suppressPackageStartupMessages({
  library(dplyr); library(pROC); library(survey); library(haven)
})

root   <- "D:/date/Development and temporal validation/2017-March2020"
proj   <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
outdir <- file.path(proj, "output")
dir.create(outdir, showWarnings = FALSE)

con <- file(file.path(outdir, "holdout_report.txt"), open = "wt", encoding = "UTF-8")
cat0 <- function(...) { cat(...); cat(..., file = con, append = TRUE) }
wtab <- function(x) { ch <- capture.output(print(x)); cat(paste(ch, collapse="\n"),"\n");
  cat0(paste(ch, collapse="\n"),"\n") }

# ---- 1. 读取 7 个 P 文件 ----
read_p <- function(pre) read_xpt(file.path(root, paste0(pre, ".xpt")))
dem  <- read_p("P_DEMO"); ui <- read_p("P_KIQ_U"); bpq <- read_p("P_BPQ")
diq  <- read_p("P_DIQ");  mcq <- read_p("P_MCQ"); dpq <- read_p("P_DPQ")
bmx  <- read_p("P_BMX")

dat <- dem %>%
  left_join(ui,  by = "SEQN") %>%
  left_join(bpq, by = "SEQN") %>%
  left_join(diq, by = "SEQN") %>%
  left_join(mcq, by = "SEQN") %>%
  left_join(dpq, by = "SEQN") %>%
  left_join(bmx, by = "SEQN")
cat0("P 池原始合并: n=", nrow(dat), " 唯一 SEQN=", length(unique(dat$SEQN)), "\n\n", sep="")

# ---- 2. 入组: 男性 / >=20 岁 / MEC 受检(RIDSTATR=2) / 有 MEC 权重 ----
n_total <- nrow(dat)
n_male  <- sum(dat$RIAGENDR == 1, na.rm = TRUE)
n_adult <- sum(dat$RIAGENDR == 1 & dat$RIDAGEYR >= 20, na.rm = TRUE)
n_mec   <- sum(dat$RIAGENDR == 1 & dat$RIDAGEYR >= 20 & dat$RIDSTATR == 2 &
               dat$WTMECPRP > 0, na.rm = TRUE)
dat <- dat %>% filter(RIAGENDR == 1, RIDAGEYR >= 20, RIDSTATR == 2, WTMECPRP > 0)
cat0(sprintf("样本流: 总 %d -> 男性 %d -> 男性>=20岁 %d -> MEC受检且有MEC权重 %d\n\n",
             n_total, n_male, n_adult, n_mec))

# ---- 3. 清洗(与推导/验证队列同规则) ----
na79 <- function(x) { x[x %in% c(7, 9)] <- NA; x }
dat$KIQ005 <- na79(dat$KIQ005); dat$KIQ010 <- na79(dat$KIQ010)
freq_score <- function(f) case_when(f == 2 ~ 1L, f == 3 ~ 2L, f == 4 ~ 3L,
                                    f == 5 ~ 4L, TRUE ~ NA_integer_)
amt_score  <- function(a) case_when(a == 1 ~ 1L, a == 2 ~ 2L, a == 3 ~ 3L,
                                    TRUE ~ NA_integer_)
dat <- dat %>% mutate(
  freq = freq_score(KIQ005), amt = amt_score(KIQ010),
  isi  = case_when(KIQ005 == 1 ~ 0L, TRUE ~ freq * amt))
dat <- dat %>% mutate(
  ui_modsev = as.integer(isi >= 3),
  ui_ge8    = as.integer(isi >= 8),
  ui_ord    = factor(case_when(isi == 0 ~ "0", isi %in% 1:2 ~ "1_2",
                               isi %in% 3:6 ~ "3_6", isi >= 8 ~ "8_12"),
                      levels = c("0","1_2","3_6","8_12"), ordered = TRUE))

dat$BPQ020  <- na79(dat$BPQ020); dat$DIQ010 <- na79(dat$DIQ010)
dat$MCQ160F <- na79(dat$MCQ160F); dat$KIQ480 <- na79(dat$KIQ480)
dpq_cols <- grep("^DPQ0[1-9]0$", names(dat), value = TRUE)
dat[dpq_cols] <- lapply(dat[dpq_cols], na79)
phq9_miss  <- rowSums(is.na(dat[dpq_cols])) > 0
phq9_score <- rowSums(dat[dpq_cols], na.rm = TRUE); phq9_score[phq9_miss] <- NA
dat <- dat %>% mutate(
  hypertension    = as.integer(BPQ020 == 1),
  diabetes        = as.integer(DIQ010 == 1),
  stroke          = as.integer(MCQ160F == 1),
  phq9_sum        = phq9_score,
  depression_phq9 = as.integer(phq9_score >= 10),
  INDFMPIR        = pmin(INDFMPIR, 5))

dat$race <- factor(dat$RIDRETH1, levels = 1:5,
  labels = c("Mexican American", "Other Hispanic", "Non-Hispanic White",
             "Non-Hispanic Black", "Other/Multiracial"))
dat$race <- relevel(dat$race, ref = "Non-Hispanic White")
dat$wt <- dat$WTMECPRP   # 预疫情池化 MEC 权重, 整池直接使用, 不除 3

# ---- 4. 事件计数与加权患病率 ----
cat0("----- P 池事件计数(未加权) -----\n")
cat0(sprintf("分析样本 n=%d  中重度事件=%d  重度及以上(ISI>=8)=%d  事件率=%.2f%%\n",
             nrow(dat), sum(dat$ui_modsev==1,na.rm=TRUE),
             sum(dat$ui_ge8==1,na.rm=TRUE), 100*mean(dat$ui_modsev,na.rm=TRUE)))
des <- svydesign(ids = ~SDMVPSU, strata = ~SDMVSTRA, nest = TRUE,
                 weights = ~wt, data = dat)
pm <- svymean(~ui_modsev, des, na.rm = TRUE); pci <- as.numeric(confint(pm))
cat0(sprintf("加权中重度患病率=%.2f%% (95%%CI %.2f–%.2f)\n\n",
             coef(pm)*100, pci[1]*100, pci[2]*100))

cat0("----- 协变量/结局缺失核对 -----\n")
miss_tab <- data.frame(
  n = nrow(dat),
  outcome_miss = sum(is.na(dat$ui_modsev)),
  bmi_miss  = sum(is.na(dat$BMXBMI)),
  pir_miss  = sum(is.na(dat$INDFMPIR)),
  hyp_miss  = sum(is.na(dat$hypertension)),
  dia_miss  = sum(is.na(dat$diabetes)),
  str_miss  = sum(is.na(dat$stroke)),
  dep_miss  = sum(is.na(dat$depression_phq9)))
wtab(miss_tab)

# ---- 5. 冻结方程套用(读取推导队列模型, 零重拟合) ----
m6   <- readRDS(file.path(outdir, "module6_fit.rds"))
fit  <- m6$fit; fmla <- m6$fmla; coef_main <- coef(fit)
model_vars <- c("RIDAGEYR","race","INDFMPIR","BMXBMI","hypertension",
                "diabetes","stroke","depression_phq9")
cc <- dat[complete.cases(dat[, c(model_vars, "ui_modsev")]), ]
cat0(sprintf("\n完整病例 CC n=%d (排除缺失 %d), CC 事件=%d (%.2f%%)\n",
             nrow(cc), nrow(dat)-nrow(cc), sum(cc$ui_modsev==1),
             100*mean(cc$ui_modsev)))

X <- model.matrix(fmla, data = cc)
X <- X[, names(coef_main), drop = FALSE]
lp <- as.numeric(X %*% coef_main)
p  <- plogis(lp); y <- cc$ui_modsev

# ---- 6. 指标函数(与 22_optimization.R 同口径) ----
calib_metrics <- function(y, lp, p) {
  g <- glm(y ~ lp, family = binomial())
  gc <- coef(g); names(gc) <- c("intercept","slope")
  se <- unname(summary(g)$coefficients[,2])
  s <- unname(gc["slope"]); i <- unname(gc["intercept"])
  prev <- mean(y); brier <- mean((p-y)^2); brier_null <- mean((y-prev)^2)
  lo <- loess(y ~ p, span=0.75, control=loess.control(surface="direct"))
  obs <- fitted(lo)
  emax <- max(abs(obs-p)); ici <- mean((obs-p)^2)
  c(slope=s, slope_lo=s-1.96*se[2], slope_hi=s+1.96*se[2],
    intercept=i, int_lo=i-1.96*se[1], int_hi=i+1.96*se[1],
    OE=mean(y)/mean(p), Brier=brier, Brier_skill=1-brier/brier_null,
    Emax=emax, ICI=ici)
}

auc_ci_boot <- function(y, p, B=1000) {
  a <- as.numeric(auc(roc(y, p, quiet=TRUE)))
  set.seed(1)
  bs <- replicate(B, { idx <- sample(seq_along(y), replace=TRUE)
    as.numeric(auc(roc(y[idx], p[idx], quiet=TRUE))) })
  c(auc=unname(a), lo=unname(quantile(bs,0.025)), hi=unname(quantile(bs,0.975)))
}

sub_perf <- function(d, label) {
  Xs <- model.matrix(fmla, data=d)[, names(coef_main), drop=FALSE]
  lps <- as.numeric(Xs %*% coef_main); ps <- plogis(lps); ys <- d$ui_modsev
  a <- auc_ci_boot(ys, ps); m <- calib_metrics(ys, lps, ps)
  cat0(sprintf("\n----- %s: n=%d 事件=%d AUC=%.3f (%.3f–%.3f) 斜率=%.3f 截距=%.3f O/E=%.3f Brier=%.4f\n",
    label, nrow(d), sum(ys==1), a["auc"], a["lo"], a["hi"],
    m["slope"], m["intercept"], m["OE"], m["Brier"]))
  list(n=nrow(d), events=sum(ys==1), auc=a, met=m)
}

# 总体
auc_p <- auc_ci_boot(y, p)
met_p <- calib_metrics(y, lp, p)
hl <- tryCatch({ h <- ResourceSelection::hoslem.test(y, p, g=10)
  sprintf("HL chi2=%.3f, p=%.4f", h$statistic, h$p.value) },
  error=function(e) "HL 计算失败")

cat0("\n===== 预疫情 P 池 冻结方程性能(CC) =====\n")
cat0(sprintf("AUC = %.3f (95%%CI %.3f–%.3f)\n", auc_p["auc"], auc_p["lo"], auc_p["hi"]))
cat0(sprintf("校准斜率 = %.3f (%.3f–%.3f)\n", met_p["slope"], met_p["slope_lo"], met_p["slope_hi"]))
cat0(sprintf("校准截距 = %.3f (%.3f–%.3f)\n", met_p["intercept"], met_p["int_lo"], met_p["int_hi"]))
cat0(sprintf("O/E = %.3f\nBrier = %.4f  Brier skill = %.3f\nEmax = %.4f  ICI = %.5f\n",
  met_p["OE"], met_p["Brier"], met_p["Brier_skill"], met_p["Emax"], met_p["ICI"]))
cat0("Hosmer-Lemeshow: ", hl, "\n")

# 年龄亚组
sub_perf(cc %>% filter(RIDAGEYR >= 40), ">=40 岁")
sub_perf(cc %>% filter(RIDAGEYR < 40),  "20-39 岁(事件少, 不稳定, 仅供参考)")

# ---- 7. DCA ----
thresholds <- seq(0.01, 0.50, by = 0.01)
dca_nb <- function(y, p, th) {
  P <- length(y); prev <- mean(y)
  nb_model <- sapply(th, function(pt) { hi <- p >= pt
    TP <- sum(hi & y==1); FP <- sum(hi & y==0); TP/P - (pt/(1-pt))*FP/P })
  nb_all <- prev - (th/(1-th))*(1-prev)
  data.frame(threshold=th, nb_model=nb_model, nb_all=nb_all, nb_none=0)
}
dca_p <- dca_nb(y, p, thresholds)
cat0("\nDCA 净获益(阈值 0.05/0.10/0.20):\n")
for (pt in c(0.05,0.10,0.20)) {
  r <- dca_p[abs(dca_p$threshold-pt)<1e-9,]
  cat0(sprintf("  pt=%.2f: model NB=%.4f, treat-all NB=%.4f\n", pt, r$nb_model, r$nb_all))
}

# ---- 8. 与现有验证队列(2013-18)并列对照 ----
m7 <- readRDS(file.path(outdir, "module7_val.rds"))
yv <- m7$y_val; pv <- m7$p_val; lpv <- m7$lp_val
met_v <- calib_metrics(yv, lpv, pv)
auc_v <- c(auc=m7$auc, lo=m7$auc_ci[1], hi=m7$auc_ci[2])

perf_csv <- data.frame(
  Metric = c("AUC (95%CI)","Calibration slope (95%CI)","Calibration intercept (95%CI)",
             "O/E ratio","Brier score","Brier skill score","Emax","ICI"),
  Validation_2013_2018 = c(
    sprintf("%.3f (%.3f–%.3f)", auc_v["auc"], auc_v["lo"], auc_v["hi"]),
    sprintf("%.3f (%.3f–%.3f)", met_v["slope"],met_v["slope_lo"],met_v["slope_hi"]),
    sprintf("%.3f (%.3f–%.3f)", met_v["intercept"],met_v["int_lo"],met_v["int_hi"]),
    sprintf("%.3f", met_v["OE"]), sprintf("%.4f", met_v["Brier"]),
    sprintf("%.3f", met_v["Brier_skill"]), sprintf("%.4f", met_v["Emax"]),
    sprintf("%.5f", met_v["ICI"])),
  Holdout_2017_Mar2020 = c(
    sprintf("%.3f (%.3f–%.3f)", auc_p["auc"], auc_p["lo"], auc_p["hi"]),
    sprintf("%.3f (%.3f–%.3f)", met_p["slope"],met_p["slope_lo"],met_p["slope_hi"]),
    sprintf("%.3f (%.3f–%.3f)", met_p["intercept"],met_p["int_lo"],met_p["int_hi"]),
    sprintf("%.3f", met_p["OE"]), sprintf("%.4f", met_p["Brier"]),
    sprintf("%.3f", met_p["Brier_skill"]), sprintf("%.4f", met_p["Emax"]),
    sprintf("%.5f", met_p["ICI"])))
write.csv(perf_csv, file.path(outdir,"holdout_performance.csv"), row.names=FALSE)

cat0("\n===== 验证队列 vs 预疫情 P 池 对照 =====\n")
wtab(perf_csv)

# ---- 9. 落盘 ----
saveRDS(list(dat=dat, cc=cc, p=p, lp=lp, y=y, auc=auc_p, met=met_p,
             dca=dca_p, coef_main=coef_main, fmla=fmla,
             met_validation=met_v, auc_validation=auc_v),
        file.path(outdir, "holdout_prepandemic.rds"))
cat0("\n完成。报告: ", file.path(outdir,"holdout_report.txt"), "\n")
close(con)
cat("完成。报告: ", file.path(outdir,"holdout_report.txt"), "\n")
