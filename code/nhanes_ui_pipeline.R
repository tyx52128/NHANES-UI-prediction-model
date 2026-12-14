# =============================================================================
# NHANES 社区男性尿失禁(UI)严重度预测模型 —— 可复现流水线骨架
# 题目: Development and temporal validation of a clinical prediction model for
#       urinary incontinence severity in community-dwelling US men:
#       NHANES 2007-2012 derivation and 2013-2018 validation
#
# 配套手册: ../NHANES男性UI严重度预测模型_方案与操作手册.md
# 运行顺序: 模块 0 -> 1 -> 2 -> 3 -> 4(定生死,先跑) -> 5 -> 6 -> 7 -> 8 -> 9 -> 10
# 说明: 本脚本为骨架; 所有映射阈值/变量名在模块 1、3 按手册风险点 3、8 锁定后写死。
# =============================================================================

## ----------------------------------------------------------------------------
## 模块 0: 环境、目录、随机种子
## ----------------------------------------------------------------------------
options(stringsAsFactors = FALSE)
set.seed(20261205)

# 0.1 项目目录(按本机实际路径修改)
proj_dir <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
dir.create(file.path(proj_dir, "output"),   showWarnings = FALSE)
setwd(proj_dir)

# 数据目录: 优先复用已下载的 E: 周期文件夹; 不存在则用项目 data/
data_dir <- if (dir.exists("E:/资料/写作/Development and temporal validation/date")) {
  "E:/资料/写作/Development and temporal validation/date"
} else {
  dir.create(file.path(proj_dir, "data"), showWarnings = FALSE)
  file.path(proj_dir, "data")
}

# 0.2 包加载(缺失则安装; 首次安装见手册 4.3)
needed_pkgs <- c("survey", "rms", "glmnet", "pROC", "mice",
                 "pmsampsize", "tableone", "haven", "dplyr", "tidyr",
                 "ggplot2", "nnet", "MASS", "nhanesA", "broom")
for (p in needed_pkgs) {
  if (!requireNamespace(p, quietly = TRUE)) install.packages(p)
}
library(dplyr); library(tidyr); library(haven)
library(survey); library(rms); library(glmnet)
library(pROC); library(mice)
library(pmsampsize); library(tableone)

## ----------------------------------------------------------------------------
## 模块 1: 读取与合并六周期数据
## ----------------------------------------------------------------------------
# 1.1 周期-文件清单(后缀字母对照手册 5.3)
cycles <- list(
  list(cycle = "2007_2008", dir = "2007-2008", suf = "E"),
  list(cycle = "2009_2010", dir = "2009-2010", suf = "F"),
  list(cycle = "2011_2012", dir = "2011-2012", suf = "G"),
  list(cycle = "2013_2014", dir = "2013-2014", suf = "H"),
  list(cycle = "2015_2016", dir = "2015-2016", suf = "I"),
  list(cycle = "2017_2018", dir = "2017-2018", suf = "J")
)

files_needed <- c("DEMO", "KIQ_U", "BPQ", "DIQ", "MCQ", "DPQ", "BMX")
base_url <- "https://wwwn.cdc.gov/Nchs/Nhanes"

# 1.2 下载(方式 A: R 内直链; 已测直链 200)。已存在本地文件则跳过下载。
download_nhanes <- function(cycle_dir, file_prefix, suf) {
  fname <- paste0(file_prefix, "_", suf, ".XPT")
  fpath <- file.path(data_dir, cycle_dir, fname)
  if (!file.exists(fpath)) {
    dir.create(dirname(fpath), showWarnings = FALSE, recursive = TRUE)
    url <- file.path(base_url, cycle_dir, fname)
    download.file(url, fpath, mode = "wb", quiet = TRUE)
  }
  fpath
}

# 1.3 逐周期读取并按 SEQN 合并, 再 bind 六周期
read_cycle <- function(cy) {
  dem <- read_xpt(download_nhanes(cy$dir, "DEMO",   cy$suf))
    ui <- read_xpt(download_nhanes(cy$dir, "KIQ_U", cy$suf))
  bpq <- read_xpt(download_nhanes(cy$dir, "BPQ",   cy$suf))
  diq <- read_xpt(download_nhanes(cy$dir, "DIQ",   cy$suf))
  mcq <- read_xpt(download_nhanes(cy$dir, "MCQ",   cy$suf))
  dpq <- read_xpt(download_nhanes(cy$dir, "DPQ",   cy$suf))
  bmx <- read_xpt(download_nhanes(cy$dir, "BMX",   cy$suf))

  out <- dem %>%
    left_join(ui,  by = "SEQN") %>%
    left_join(bpq, by = "SEQN") %>%
    left_join(diq, by = "SEQN") %>%
    left_join(mcq, by = "SEQN") %>%
    left_join(dpq, by = "SEQN") %>%
    left_join(bmx, by = "SEQN") %>%
    mutate(cycle = cy$cycle)
  out
}

raw <- bind_rows(lapply(cycles, read_cycle))

# 1.4 检查点: 行数、重复 SEQN、逐周期 KIQ005/KIQ010/夜尿变量标签
cat("总行数:", nrow(raw), "\n")
cat("重复 SEQN:", sum(duplicated(raw$SEQN)), "\n")
for (v in c("KIQ005", "KIQ010")) {
  cat("\n===", v, "频次(全周期) ===\n"); print(table(raw[[v]], useNA = "ifany"))
}
# 夜尿变量跨周期编号可能为 KIQ480 或 KIQ481, 以代码本标签为准:
if ("KIQ480" %in% names(raw)) raw$nocturia <- raw$KIQ480
if ("KIQ481" %in% names(raw)) raw$nocturia <- raw$KIQ481

## ----------------------------------------------------------------------------
## 模块 2: 人群筛选
## ----------------------------------------------------------------------------
# 目标: 男性、>=20 岁、MEC 受检(WTMEC2YR>0)、UI 题有应答
dat <- raw %>%
  filter(RIAGENDR == 1, RIDAGEYR >= 20, WTMEC2YR > 0)

# Fig 1 样本流计数(逐格填入手册 Fig 1)
n_total      <- nrow(raw)
n_male       <- sum(raw$RIAGENDR == 1)
n_adult      <- sum(raw$RIAGENDR == 1 & raw$RIDAGEYR >= 20)
n_mec        <- sum(raw$RIAGENDR == 1 & raw$RIDAGEYR >= 20 & raw$WTMEC2YR > 0)
cat(sprintf("样本流: 总 %d -> 男 %d -> >=20 岁 %d -> MEC %d\n",
            n_total, n_male, n_adult, n_mec))

## ----------------------------------------------------------------------------
## 模块 3: 构建 Sandvik ISI 与三个结局
## ----------------------------------------------------------------------------
# 3.1 7=Refused, 9=Don't know, .=Missing 统一 NA
na_codes <- function(x) { x[x %in% c(7, 9)] <- NA; x }
dat <- dat %>%
  mutate(across(c(KIQ005, KIQ010), na_codes))

# 3.2 ISI 编码顺序(不可颠倒):
#   (a) Never(KIQ005==1) -> ISI=0
#   (b) 非 Never: 频率分 x 量分; 频率映射表按手册风险点 3 锁定后在此写死
#   注意: code 5(every day/night) 并入哪一档是预声明决策点, 见手册风险点 3
freq_score <- function(f) {
  # TODO(锁定前勿提交): 按 Sandvik 2000 原始量表 + 1 篇已发表 NHANES ISI 研究确定
  # 候选映射 A: 1->1, 2->2, 3->3, 4->4, 5->4 (weekly/daily 合并最高档)
  case_when(
    f == 1 ~ 0L,
    f == 2 ~ 1L,
    f == 3 ~ 2L,
    f == 4 ~ 3L,
    f == 5 ~ 3L,
    TRUE ~ NA_integer_
  )
}
amount_score <- function(a) {
  case_when(a == 1 ~ 1L, a == 2 ~ 2L, a == 3 ~ 3L, TRUE ~ NA_integer_)
}

dat <- dat %>%
  mutate(
    freq = freq_score(KIQ005),
    amt  = amount_score(KIQ010),
    isi  = case_when(
      KIQ005 == 1 ~ 0L,
      TRUE ~ freq * amt
    )
  )

# 3.3 三个结局
dat <- dat %>%
  mutate(
    ui_modsev = as.integer(isi >= 3),          # 主结局: 中重度及以上
    ui_ge8    = as.integer(isi >= 8),         # 敏感结局 1: 重度+极重度
    ui_ord    = factor(
      case_when(isi == 0 ~ "0", isi %in% 1:2 ~ "1_2",
                isi %in% 3:6 ~ "3_6", isi >= 8 ~ "8_12"),
      levels = c("0", "1_2", "3_6", "8_12"), ordered = TRUE)
  )

# 3.4 检查点: ISI 取值范围、Never 人群、各结局例数
cat("\nISI 取值分布:\n"); print(table(dat$isi, useNA = "ifany"))
stopifnot(all(dat$isi[dat$KIQ005 == 1] == 0, na.rm = TRUE))
cat("\n主结局 ui_modsev 例数:\n"); print(table(dat$ui_modsev, useNA = "ifany"))

# 3.5 协变量清洗(基于已下载数据核查结果, 见手册 5.5)
# 7=Refused, 9=Don't know 统一 NA; 二分类题 1=是, 2=否
bin_recode <- function(x) { x[x %in% c(7, 9)] <- NA; x }
dat <- dat %>%
  mutate(
    BPQ020  = bin_recode(BPQ020),
    DIQ010  = bin_recode(DIQ010),
    MCQ160F = bin_recode(MCQ160F),
    hypertension = as.integer(BPQ020 == 1),
    # DIQ010: 1=糖尿病, 2=否, 3=临界(前期/空腹血糖受损);
    # 主分析 3 归非糖尿病; 敏感性分析剔除 code 3 再验系数方向
    diabetes = as.integer(DIQ010 == 1),
    stroke   = as.integer(MCQ160F == 1)
  )

# PHQ-9: 先把 7/9 置 NA 再求和(否则拒答/不知道被当分值计入, 总分虚高; 理论上限 27)
# 九题任一缺失/拒答 -> 总分与抑郁判定置 NA, 交 MICE, 不用剩余题目凑分
dpq_cols <- grep("^DPQ0[1-9]0$", names(dat), value = TRUE)
dat[dpq_cols] <- lapply(dat[dpq_cols], bin_recode)
phq9_miss   <- rowSums(is.na(dat[dpq_cols])) > 0
phq9_score  <- rowSums(dat[dpq_cols], na.rm = TRUE)
phq9_score[phq9_miss] <- NA
dat$phq9_sum        <- phq9_score
dat$depression_phq9 <- as.integer(phq9_score >= 10)
stopifnot(max(dat$phq9_sum, na.rm = TRUE) <= 27)

## ----------------------------------------------------------------------------
## 模块 4: 事件计数与样本量判定(定生死, 先跑这一步再建模)
## ----------------------------------------------------------------------------
dat <- dat %>% mutate(cohort = ifelse(cycle %in% c("2007_2008", "2009_2010", "2011_2012"),
                                      "derivation", "validation"))

deriv <- dat %>% filter(cohort == "derivation")
val   <- dat %>% filter(cohort == "validation")

# 4.1 推导队列未加权事件数 + 分年龄层
cat("\n=== 推导队列事件计数 ===\n")
print(table(deriv$ui_modsev))
deriv <- deriv %>% mutate(age_grp = cut(RIDAGEYR, c(19, 39, 59, 150),
                                        labels = c("20-39", "40-59", ">=60")))
print(table(deriv$age_grp, deriv$ui_modsev, useNA = "ifany"))

# 4.2 加权患病率(survey 设计, 权重 /3)
# 权重公式内不能直接写除法, 须先落成 wt 列; survey 4.5 需显式 na.rm=TRUE
deriv$wt <- deriv$WTMEC2YR / 3
des_deriv <- svydesign(ids = ~SDMVPSU, strata = ~SDMVSTRA, nest = TRUE,
                       weights = ~wt, data = deriv)
prev_w <- svymean(~ui_modsev, des_deriv, na.rm = TRUE)
cat("加权患病率:", round(coef(prev_w) * 100, 2), "%\n")

# 4.3 pmsampsize 门槛(二分类, C=0.72, 6 参数, 患病率取上一步加权值)
prev_est <- as.numeric(coef(prev_w))
samp <- pmsampsize(type = "b", cstatistic = 0.72, parameters = 6,
                   prevalence = prev_est)
cat(sprintf("pmsampsize: n=%s, 所需事件=%.1f, EPP=%.1f\n",
            samp$sample_size, samp$events, samp$EPP))

# 4.4 三数并排: 未加权事件 / 有效事件(DEFF≈2) / 所需事件
events_raw   <- sum(deriv$ui_modsev == 1, na.rm = TRUE)
events_eff   <- events_raw / 2                       # DEFF≈2 折算, 保守口径
events_need  <- samp$events
cat(sprintf("\n三数并排: 未加权事件 %d | 有效事件(DEFF2) %.0f | 所需事件 %.1f\n",
            events_raw, events_eff, events_need))

# 4.5 分流规则(手册 7)
if (events_eff >= 150) {
  strategy <- "lasso_then_refit"
} else if (events_eff >= 80) {
  strategy <- "aic_backward_5vars"
} else {
  strategy <- "ridge_or_elasticnet; ui_ge8 association only"
}
cat("建模策略:", strategy, "\n")
# 硬门槛: 有效事件 >= 86(EPP≈14); 低于此值不得报 6 参数普通 logistic 主模型

## ----------------------------------------------------------------------------
## 模块 5: 加权基线表(Table 1)
## ----------------------------------------------------------------------------
vars_table1 <- c("RIDAGEYR", "RIDRETH1", "INDFMPIR", "BMXBMI",
                 "hypertension", "diabetes", "stroke", "depression_phq9",
                 "nocturia", "age_grp")

# 抑郁二分类已在模块 3.5 完成(7/9 置 NA 后 PHQ-9 求和 >=10)

# 分类变量声明
cat_vars <- c("RIDRETH1", "hypertension", "diabetes", "stroke",
              "depression_phq9", "age_grp")

tab1 <- svyCreateTableOne(vars = vars_table1, strata = "ui_modsev",
                          data = des_deriv, factorVars = cat_vars,
                          showAllLevel = TRUE)
print(tab1, showAllLevel = TRUE, smd = TRUE)
# 导出: 见模块 10

## ----------------------------------------------------------------------------
## 模块 6: 推导队列建模
## ----------------------------------------------------------------------------
# 6.1 建模数据集(完整病例先行; MICE 敏感性见模块 8)
model_vars <- c("RIDAGEYR", "RIDRETH1", "INDFMPIR", "BMXBMI",
                "hypertension", "diabetes", "stroke", "depression_phq9")
cc <- deriv[complete.cases(deriv[, c(model_vars, "ui_modsev")]), ]

x <- model.matrix(~ RIDAGEYR + RIDRETH1 + INDFMPIR + BMXBMI +
                    hypertension + diabetes + stroke + depression_phq9,
                  data = cc)[, -1]
y <- cc$ui_modsev

# 6.2 路径 A: LASSO(alpha=1, 10 折 CV) 选变量, 再重拟合普通 logistic
cv_lasso <- cv.glmnet(x, y, family = "binomial", alpha = 1, nfolds = 10)
coef_lam_min <- coef(cv_lasso, s = "lambda.min")
selected <- rownames(coef_lam_min)[which(coef_lam_min[, 1] != 0)]
cat("LASSO 非零变量:", paste(selected, collapse = ", "), "\n")

# 主报告模型: 保留变量重拟合(可解释, 可列线图)
fmla <- as.formula(paste("ui_modsev ~", paste(selected, collapse = " + ")))
fit_main <- glm(fmla, data = cc, family = binomial())
summary(fit_main)

# 6.3 路径 B: 事件 80-150 时 AIC 后向(年龄强制保留)
fit_full <- glm(ui_modsev ~ RIDAGEYR + RIDRETH1 + INDFMPIR + BMXBMI +
                  hypertension + diabetes + stroke + depression_phq9,
                data = cc, family = binomial())
fit_aic <- step(fit_full, direction = "backward", trace = FALSE)

# 6.4 非线性检验: 年龄/BMI/PIR 用 RCS 查非线性(示例年龄)
fit_rcs <- lrm(ui_modsev ~ rcs(RIDAGEYR, 4) + RIDRETH1 + INDFMPIR + BMXBMI +
                 hypertension + diabetes + stroke + depression_phq9, data = cc)
anova(fit_rcs)  # 若非线性项不显著, 改连续项入模

# 6.5 稀疏性备选: Firth 仅用于分离时的敏感性系数估计
# library(logistf); fit_firth <- logistf(fmla, data = cc)

## ----------------------------------------------------------------------------
## 模块 7: 冻结方程 + 时间外部验证(2013-2018)
## ----------------------------------------------------------------------------
# 7.1 冻结截距与系数, 套到验证队列(零重选/零重训/零重校准)
coef_main <- coef(fit_main)
X_val <- model.matrix(~ RIDAGEYR + RIDRETH1 + INDFMPIR + BMXBMI +
                        hypertension + diabetes + stroke + depression_phq9,
                      data = val)[, names(coef_main)[-1]]
lp_val  <- as.numeric(X_val %*% coef_main[-1] + coef_main[1])
p_val   <- plogis(lp_val)

# 7.2 验证队列区分度
roc_val <- roc(val$ui_modsev, p_val, quiet = TRUE)
auc_val <- as.numeric(auc(roc_val))
# bootstrap 1000 次 AUC 95% CI
set.seed(1)
boot_auc <- bootstrap.ci(val$ui_modsev, p_val, n = 1000)  # 辅助函数见脚本末
cat(sprintf("验证队列 AUC = %.3f\n", auc_val))

# 7.3 校准: 斜率/截距、Brier、HL
cal_val <- calibrate(ltm(fit_main), method = "boot", B = 1000)  # rms 内部 optimism
brier_val <- mean((p_val - val$ui_modsev)^2)
hl_val <- hoslem.test(val$ui_modsev, p_val, g = 10)

# 7.4 临床效用: DCA 净获益(手写标准公式, 不依赖 rmda)
# NB(pt) = TP/P - [pt/(1-pt)]*FP/P; treat-all 参照线, treat-none = 0
thresholds <- seq(0.01, 0.5, by = 0.01)
dca_nb <- function(y, p, thresholds) {
  P <- length(y); prev <- mean(y, na.rm = TRUE)
  nb_model <- sapply(thresholds, function(pt) {
    hi <- p >= pt
    TP <- sum(hi & y == 1, na.rm = TRUE)
    FP <- sum(hi & y == 0, na.rm = TRUE)
    TP/P - (pt/(1-pt)) * FP/P
  })
  nb_all <- prev - (thresholds/(1-thresholds)) * (1 - prev)
  data.frame(threshold = thresholds, nb_model = nb_model,
             nb_all = nb_all, nb_none = 0)
}
dca_val <- dca_nb(val$ui_modsev, p_val, thresholds)
# 成图见模块 9(推导/验证双面板, 黑白兼容)

# 7.5 Table 3: 推导/验证 AUC、校准斜率/截距、Brier、HL 汇总
# 重校准(仅敏感性): 用验证队列拟合截距/斜率调整, 单列并标注非主模型

## ----------------------------------------------------------------------------
## 模块 8: 敏感性分析(骨架)
## ----------------------------------------------------------------------------
# 8.1 完整病例 vs MICE(m=20; 二分类 logreg / 连续 pmm; 结局不参与插补)
imp <- mice(deriv[, c(model_vars, "ui_modsev")], m = 20,
            method = c(rep("pmm", length(model_vars)), "logreg"),
            printFlag = FALSE, seed = 20261205)
# 对每个插补集重复模块 6 主模型, 合并 Rubin 规则估计

# 8.2 ISI 替代映射(code 5 另一种处理) 比较事件数与系数方向
# 8.3 重校准后表现(单列敏感性)
# 8.4 隔离周期 2017-March 2020: 仅评估漂移方向, 不并入训练
# 8.5 亚组交互: 预声明年龄/种族/BMI/糖尿病/抑郁; 交互 p 值 Bonferroni/FDR

## ----------------------------------------------------------------------------
## 模块 9: 成图(骨架)
## ----------------------------------------------------------------------------
# Fig 1 样本流程图(按模块 2 计数绘制)
# Fig 2 列线图: nomogram(fit_rcs, ...)
# Fig 3 校准曲线: 推导 + 验证双面板
# Fig 4 DCA: 推导 + 验证
# 黑白兼容: 线条形状/灰度区分, 不单靠颜色; 导出 >=300 dpi

## ----------------------------------------------------------------------------
## 模块 10: 结果导出
## ----------------------------------------------------------------------------
# write.csv(print(tab1, printToggle = FALSE), "output/Table1_baseline.csv")
# write.csv(summary(fit_main)$coef,          "output/Table2_regression.csv")
# ggsave("output/Fig3_calibration.pdf", width = 7, height = 5, dpi = 300)

## ============================================================================
## 辅助函数
## ============================================================================
bootstrap.ci <- function(y, p, n = 1000) {
  set.seed(1)
  aucs <- replicate(n, {
    idx <- sample(seq_along(y), replace = TRUE)
    as.numeric(auc(roc(y[idx], p[idx], quiet = TRUE)))
  })
  quantile(aucs, c(0.025, 0.975))
}
hoslem.test <- function(y, p, g = 10) {
  # Hosmer-Lemeshow 拟合优度检验(简化实现; 正式投稿可改用 ResourceSelection 包)
  grp <- cut(p, breaks = quantile(p, probs = seq(0, 1, length.out = g + 1)),
             include.lowest = TRUE)
  obs <- tapply(y, grp, sum); exp <- tapply(p, grp, sum)
  ngr <- tapply(y, grp, length)
  chi <- sum((obs - exp)^2 / (exp * (1 - exp / ngr)), na.rm = TRUE)
  pval <- pchisq(chi, df = g - 2, lower.tail = FALSE)
  list(chi = chi, p = pval)
}
