# 00_check_files.R —— 核对已下载 NHANES XPT 文件: 可打开性 / 关键变量 / SEQN 重复
root <- "E:/资料/写作/Development and temporal validation/date"

cycles <- data.frame(
  dir = c("2007-2008","2009-2010","2011-2012","2013-2014","2015-2016","2017-2018"),
  suf = c("E","F","G","H","I","J"),
  stringsAsFactors = FALSE
)

expected <- list(
  DEMO   = c("SEQN","RIAGENDR","RIDAGEYR","INDFMPIR","WTMEC2YR","SDMVPSU","SDMVSTRA"),
  KIQ_U  = c("SEQN","KIQ005","KIQ010","KIQ042","KIQ044","KIQ046"),
  BPQ    = c("SEQN","BPQ020"),
  DIQ    = c("SEQN","DIQ010"),
  MCQ    = c("SEQN","MCQ160F"),
  DPQ    = paste0("DPQ0",1:9,"0"),
  BMX    = c("SEQN","BMXBMI")
)

# 种族变量: RIDRETH1 优先, 缺失则 RIDRETH3
race_check <- c("RIDRETH1","RIDRETH3")

all_ok <- TRUE
for (k in seq_len(nrow(cycles))) {
  cy <- cycles$dir[k]; sf <- cycles$suf[k]
  cat("\n=================", cy, "(", sf, ") =================\n")
  for (pref in names(expected)) {
    f <- file.path(root, cy, paste0(pref, "_", sf, ".xpt"))
    if (!file.exists(f)) {
      cat(sprintf("[缺失] %s_%s.xpt\n", pref, sf)); all_ok <- FALSE; next
    }
    dat <- tryCatch(foreign::read.xport(f), error = function(e) e)
    if (inherits(dat, "error")) {
      cat(sprintf("[打不开] %s: %s\n", basename(f), dat$message)); all_ok <- FALSE; next
    }
    miss <- setdiff(expected[[pref]], names(dat))
    extra_race <- if (pref == "DEMO") setdiff(race_check, names(dat)) else character(0)
    dup  <- anyDuplicated(dat$SEQN)
    msg  <- sprintf("%-9s n=%5d  cols=%3d  缺变量: %s",
                    paste0(pref,"_",sf), nrow(dat), ncol(dat),
                    if (length(miss)) paste(miss, collapse=",") else "无")
    if (pref == "DEMO" && length(extra_race) < 2)
      msg <- paste0(msg, " | 种族列: ", paste(intersect(race_check, names(dat)), collapse="/"))
    if (dup > 0) { msg <- paste0(msg, " | [SEQN重复 ", dup, "]"); all_ok <- FALSE }
    if (length(miss) > 0) all_ok <- FALSE
    cat(msg, "\n")
  }
}
cat("\n==== 总体:", if (all_ok) "全部通过" else "存在问题, 见上方标记", "====\n")
