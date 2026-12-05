# =============================================================================
# 模块 1-4: 数据读取合并 -> 人群筛选 -> ISI/结局 -> 事件计数与样本量判定
# 数据源: D:/date/Development and temporal validation/<cycle>/<PREFIX>_<suf>.xpt
# 输出:   output/module1_4_report.txt + output/merged_deriv_val.rds
# =============================================================================
options(stringsAsFactors = FALSE)
set.seed(20261205)
library(dplyr)

root   <- "D:/date/Development and temporal validation"
outdir <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat/output"
dir.create(outdir, showWarnings = FALSE)
report <- file.path(outdir, "module1_4_report.txt")
con <- file(report, open = "wt", encoding = "UTF-8")
cat0 <- function(...) cat(..., file = con, append = TRUE)
catc <- function(...) { cat(...); cat0(...) }
wtab <- function(x) {
  ch <- capture.output(print(x))
  cat(paste(ch, collapse = "\n"), "\n")
  cat0(paste(ch, collapse = "\n"), "\n")
}

cycles <- data.frame(
  dir   = c("2007-2008","2009-2010","2011-2012","2013-2014","2015-2016","2017-2018"),
  suf   = c("E","F","G","H","I","J"),
  cohort= c("derivation","derivation","derivation","validation","validation","validation"),
  stringsAsFactors = FALSE
)

read_cycle <- function(cy) {
  p <- function(pre) foreign::read.xport(file.path(root, cy$dir, paste0(pre, "_", cy$suf, ".xpt")))
  dem <- p("DEMO"); ui <- p("KIQ_U"); bpq <- p("BPQ"); diq <- p("DIQ")
  mcq <- p("MCQ"); dpq <- p("DPQ"); bmx <- p("BMX")
  dem %>%
    left_join(ui,  by = "SEQN") %>%
    left_join(bpq, by = "SEQN") %>%
    left_join(diq, by = "SEQN") %>%
    left_join(mcq, by = "SEQN") %>%
    left_join(dpq, by = "SEQN") %>%
    left_join(bmx, by = "SEQN") %>%
    mutate(cycle = cy$dir, cohort = cy$cohort)
}

raw <- bind_rows(lapply(seq_len(nrow(cycles)), function(i) read_cycle(cycles[i, ])))
catc("模块1 读取完成: 总行数", nrow(raw), " 唯一SEQN", length(unique(raw$SEQN)), "\n")

# ---- 模块2 人群筛选(样本流) ----
n_total <- nrow(raw)
n_male  <- sum(raw$RIAGENDR == 1, na.rm = TRUE)
n_adult <- sum(raw$RIAGENDR == 1 & raw$RIDAGEYR >= 20, na.rm = TRUE)
n_mec   <- sum(raw$RIAGENDR == 1 & raw$RIDAGEYR >= 20 & raw$WTMEC2YR > 0, na.rm = TRUE)

dat <- raw %>%
  filter(RIAGENDR == 1, RIDAGEYR >= 20, WTMEC2YR > 0)

# ---- 模块3 ISI 与结局 ----
na79 <- function(x) { x[x %in% c(7, 9)] <- NA; x }
dat$KIQ005 <- na79(dat$KIQ005); dat$KIQ010 <- na79(dat$KIQ010)

# Sandvik 映射(依据 Sandvik 2000 / Minassian 2003 Table5):
# 频率: 2<月=1, 3月=2, 4周=3, 5日=4; 量: 1滴=1, 2小股=2, 3多=3
freq_score <- function(f) case_when(f == 2 ~ 1L, f == 3 ~ 2L, f == 4 ~ 3L,
                                    f == 5 ~ 4L, TRUE ~ NA_integer_)
amt_score  <- function(a) case_when(a == 1 ~ 1L, a == 2 ~ 2L, a == 3 ~ 3L,
                                    TRUE ~ NA_integer_)
dat <- dat %>%
  mutate(
    freq = freq_score(KIQ005),
    amt  = amt_score(KIQ010),
    isi  = case_when(KIQ005 == 1 ~ 0L, TRUE ~ freq * amt)
  )
dat <- dat %>%
  mutate(
    ui_modsev = as.integer(isi >= 3),
    ui_ge8    = as.integer(isi >= 8),
    ui_ord    = factor(case_when(isi == 0 ~ "0", isi %in% 1:2 ~ "1_2",
                                 isi %in% 3:6 ~ "3_6", isi >= 8 ~ "8_12"),
                       levels = c("0","1_2","3_6","8_12"), ordered = TRUE)
  )

# 协变量清洗
dat$BPQ020  <- na79(dat$BPQ020); dat$DIQ010 <- na79(dat$DIQ010); dat$MCQ160F <- na79(dat$MCQ160F)
dat$KIQ480  <- na79(dat$KIQ480)  # 夜尿: 7=拒答 9=不知道 -> NA
dpq_cols <- grep("^DPQ0[1-9]0$", names(dat), value = TRUE)
dat[dpq_cols] <- lapply(dat[dpq_cols], na79)
# PHQ-9: 9 题任一缺失/拒答 -> 总分与抑郁判定置 NA, 后续交 MICE 填补
phq9_miss <- rowSums(is.na(dat[dpq_cols])) > 0
phq9_score <- rowSums(dat[dpq_cols], na.rm = TRUE)
phq9_score[phq9_miss] <- NA
dat <- dat %>% mutate(
  hypertension    = as.integer(BPQ020 == 1),
  diabetes        = as.integer(DIQ010 == 1),
  stroke          = as.integer(MCQ160F == 1),
  phq9_sum        = phq9_score,
  depression_phq9 = as.integer(phq9_score >= 10)
)

# ---- 模块4 事件计数 ----
catc("\n================= 样本流(全样本) =================\n")
catc(sprintf("总样本 %d -> 男性 %d -> 男性且>=20岁 %d -> 有MEC权重 %d\n",
             n_total, n_male, n_adult, n_mec))

catc("\n================= 分周期事件计数(未加权) =================\n")
cycle_tab <- dat %>% group_by(cycle, cohort) %>%
  summarise(n = n(),
            modsev = sum(ui_modsev == 1, na.rm = TRUE),
            ge8    = sum(ui_ge8 == 1, na.rm = TRUE),
            .groups = "drop")
wtab(cycle_tab)

# ISI 分布
catc("\nISI 取值分布(合并六周期):\n")
wtab(table(dat$isi, useNA = "ifany"))

# 加权患病率函数
prev_fun <- function(d, y) {
  d$wt <- d$WTMEC2YR / 3
  des <- survey::svydesign(ids = ~SDMVPSU, strata = ~SDMVSTRA, nest = TRUE,
                           weights = ~wt, data = d)
  m <- survey::svymean(as.formula(paste0("~", y)), des, na.rm = TRUE)
  ci <- as.numeric(confint(m))
  c(prev = as.numeric(coef(m)), low = ci[1], high = ci[2])
}

summarize_cohort <- function(d, label) {
  n <- nrow(d)
  ev_raw <- sum(d$ui_modsev == 1, na.rm = TRUE)
  ev_ge8 <- sum(d$ui_ge8 == 1, na.rm = TRUE)
  pv <- prev_fun(d, "ui_modsev")
  p_prev <- pv["prev"]
  # 设计效应 DEFF≈2 折算有效事件(保守口径)
  ev_eff <- ev_raw / 2
  sp <- pmsampsize::pmsampsize(type = "b", cstatistic = 0.72,
                               parameters = 6, prevalence = p_prev)
  ev_need <- sp$events
  epp <- ev_raw / 6
  catc(sprintf("\n----- %s -----\n", label))
  catc(sprintf("样本 n=%d  中重度事件(未加权)=%d  重度及以上=%d\n", n, ev_raw, ev_ge8))
  catc(sprintf("加权患病率=%.2f%% (95%%CI %.2f–%.2f)\n", p_prev*100, pv["low"]*100, pv["high"]*100))
  catc(sprintf("三数并排: 未加权事件 %d | 有效事件(DEFF2) %.0f | pmsampsize 所需事件 %.1f | EPP=%.1f\n",
               ev_raw, ev_eff, ev_need, epp))
  # 路径判定
  if (ev_eff >= 150)      strat <- "路径A: LASSO(α=1,cv)选6变量后重拟合普通logistic"
  else if (ev_eff >= 80) strat <- "路径B: 砍至5变量, AIC后向选择"
  else                    strat <- "路径C: ridge/弹性网保校准; ISI≥8仅报关联"
  catc("建模策略判定: ", strat, "\n")
  invisible(list(n=n, ev_raw=ev_raw, ev_ge8=ev_ge8, prev=p_prev,
                 ev_eff=ev_eff, ev_need=ev_need, epp=epp, strategy=strat))
}

deriv <- dat %>% filter(cohort == "derivation")
val   <- dat %>% filter(cohort == "validation")
s_der <- summarize_cohort(deriv, "推导队列 2007–2012")
s_val <- summarize_cohort(val,   "验证队列 2013–2018")

# 推导队列分年龄层事件
catc("\n----- 推导队列分年龄层事件(未加权) -----\n")
deriv <- deriv %>% mutate(age_grp = cut(RIDAGEYR, c(19,39,59,150),
                                        labels = c("20-39","40-59",">=60")))
age_tab <- deriv %>% group_by(age_grp) %>%
  summarise(n=n(), modsev=sum(ui_modsev==1,na.rm=TRUE),
            ge8=sum(ui_ge8==1,na.rm=TRUE), .groups="drop")
wtab(age_tab)

# ---- 附加核对: 变量缺失与完整性 ----
catc("\n----- 协变量/结局缺失核对 -----\n")
miss_tab <- dat %>% group_by(cohort) %>% summarise(
  n = n(),
  outcome_miss = sum(is.na(ui_modsev)),
  bmi_miss  = sum(is.na(BMXBMI)),
  pir_miss  = sum(is.na(INDFMPIR)),
  hyp_miss  = sum(is.na(hypertension)),
  dia_miss  = sum(is.na(diabetes)),
  str_miss  = sum(is.na(stroke)),
  dep_miss  = sum(is.na(depression_phq9)),
  noct_miss = sum(is.na(KIQ480)),
  .groups = "drop")
wtab(as.data.frame(miss_tab))
catc("PHQ-9 总分清洗后范围: ", min(dat$phq9_sum, na.rm = TRUE),
    "–", max(dat$phq9_sum, na.rm = TRUE),
    "  抑郁(>=10)人数: ", sum(dat$depression_phq9 == 1, na.rm = TRUE), "\n")

# 保存合并数据供后续模块复用
saveRDS(dat, file.path(outdir, "merged_deriv_val.rds"))
cat0("\n完成。报告: ", report, "\n")
close(con)
cat("完成。报告: ", report, "\n")
