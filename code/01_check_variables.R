# 01_check_variables.R —— 变量取值分布与编码核查
root <- "E:/资料/写作/Development and temporal validation/date"
cycles <- data.frame(
  dir = c("2007-2008","2009-2010","2011-2012","2013-2014","2015-2016","2017-2018"),
  suf = c("E","F","G","H","I","J"), stringsAsFactors = FALSE
)

for (k in seq_len(nrow(cycles))) {
  cy <- cycles$dir[k]; sf <- cycles$suf[k]
  cat("\n=================", cy, "=================\n")
  kiq <- foreign::read.xport(file.path(root, cy, paste0("KIQ_U_", sf, ".xpt")))
  demo <- foreign::read.xport(file.path(root, cy, paste0("DEMO_", sf, ".xpt")))
  dpq <- foreign::read.xport(file.path(root, cy, paste0("DPQ_", sf, ".xpt")))
  bmx <- foreign::read.xport(file.path(root, cy, paste0("BMX_", sf, ".xpt")))
  bpq <- foreign::read.xport(file.path(root, cy, paste0("BPQ_", sf, ".xpt")))
  diq <- foreign::read.xport(file.path(root, cy, paste0("DIQ_", sf, ".xpt")))
  mcq <- foreign::read.xport(file.path(root, cy, paste0("MCQ_", sf, ".xpt")))

  cat("[KIQ005 频率] "); print(table(kiq$KIQ005, useNA = "ifany"))
  cat("[KIQ010 尿量] "); print(table(kiq$KIQ010, useNA = "ifany"))
  noc <- grep("KIQ48[01]", names(kiq), value = TRUE)
  cat("[夜尿变量名] ", paste(noc, collapse = ", "), "\n")
  if (length(noc)) { cat("[夜尿取值] "); print(table(kiq[[noc[1]]], useNA = "ifany")) }

  dpq_cols <- grep("^DPQ0[1-9]0$", names(dpq), value = TRUE)
  phq <- rowSums(dpq[, dpq_cols], na.rm = TRUE)
  cat(sprintf("[PHQ-9] 题数=%d 总分范围=%d–%d  >=10 人数=%d\n",
              length(dpq_cols), min(phq, na.rm=TRUE), max(phq, na.rm=TRUE), sum(phq>=10, na.rm=TRUE)))

  cat("[RIAGENDR] "); print(table(demo$RIAGENDR, useNA = "ifany"))
  cat(sprintf("[RIDAGEYR] 范围 %d–%d\n", min(demo$RIDAGEYR, na.rm=TRUE), max(demo$RIDAGEYR, na.rm=TRUE)))
  cat(sprintf("[INDFMPIR] 范围 %.2f–%.2f  =5 截顶人数=%d\n",
              min(demo$INDFMPIR, na.rm=TRUE), max(demo$INDFMPIR, na.rm=TRUE),
              sum(demo$INDFMPIR==5, na.rm=TRUE)))
  cat(sprintf("[BMXBMI] 范围 %.1f–%.1f  缺失=%d\n",
              min(bmx$BMXBMI, na.rm=TRUE), max(bmx$BMXBMI, na.rm=TRUE), sum(is.na(bmx$BMXBMI))))
  cat("[BPQ020 高血压] "); print(table(bpq$BPQ020, useNA = "ifany"))
  cat("[DIQ010 糖尿病] "); print(table(diq$DIQ010, useNA = "ifany"))
  cat("[MCQ160F 卒中] "); print(table(mcq$MCQ160F, useNA = "ifany"))
}
