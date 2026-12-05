# =============================================================================
# 终稿表件格式化: Table2 P值/OR 精度, TableS1 补 bootstrap CI
# 原始明细表保留不动, 输出 *_final.csv 供投稿制表
# =============================================================================
options(stringsAsFactors = FALSE)
outdir <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat/output"
tdir  <- file.path(outdir, "tables")

fmt_p <- function(p) {
  ifelse(is.na(p), "", ifelse(p < 0.001, "<0.001", sprintf("%.3f", p)))
}
r3 <- function(x) sprintf("%.3f", round(x, 3))

# ---------- Table2 回归结果 ----------
t2 <- read.csv(file.path(tdir, "Table2_regression.csv"), check.names=FALSE)
t2f <- t2
for (v in c("CC_OR","CC_lo","CC_hi","MICE_OR","MICE_lo","MICE_hi")) t2f[[v]] <- r3(t2f[[v]])
t2f$CC_p   <- fmt_p(t2$CC_p)
t2f$MICE_p <- fmt_p(t2$MICE_p)
write.csv(t2f, file.path(tdir, "Table2_regression_final.csv"), row.names=FALSE)
cat("Table2 final 已输出:", nrow(t2f), "行\n")

# ---------- TableS1 NRI/IDI 点估计 + CI ----------
pt <- read.csv(file.path(tdir, "TableS1_NRI_IDI.csv"), check.names=FALSE)
ci <- read.csv(file.path(outdir, "opt_nri_idi_ci.csv"), check.names=FALSE)
# 匹配键: Comparison 归一化
norm <- function(x) gsub("\\s+", " ", tolower(trimws(x)))
ci$key <- norm(ci$Comparison)
pt$comp_base <- gsub("\\s*\\(.*\\)", "", pt$Comparison)
pt$key <- norm(pt$comp_base)
alias <- c("parsimonious vs full" = "p2 vs full")
pt$key <- ifelse(pt$key %in% names(alias), alias[pt$key], pt$key)
ci_map <- setNames(ci$CI_lo, paste(ci$key, ci$Metric))
ci_hi  <- setNames(ci$CI_hi, paste(ci$key, ci$Metric))

ci_cell <- function(key, metric, point) {
  lo <- ci_map[paste(key, metric)]; hi <- ci_hi[paste(key, metric)]
  if (is.na(lo)) return(sprintf("%.3f", point))
  sprintf("%.3f (%.3f–%.3f)", point, lo, hi)
}

rows <- list()
for (i in seq_len(nrow(pt))) {
  k <- pt$key[i]
  rows[[i]] <- data.frame(
    Comparison = pt$Comparison[i],
    IDI   = ci_cell(k, "IDI", pt$IDI[i]),
    NRI   = ci_cell(k, "NRI", pt$NRI[i]),
    Up_event   = ci_cell(k, "up_event", pt$up_event[i]),
    Down_event = ci_cell(k, "down_event", pt$down_event[i]),
    Up_control   = ci_cell(k, "up_control", pt$up_control[i]),
    Down_control = ci_cell(k, "down_control", pt$down_control[i]),
    stringsAsFactors = FALSE)
}
s1 <- do.call(rbind, rows)
write.csv(s1, file.path(tdir, "TableS1_NRI_IDI_final.csv"), row.names=FALSE)
cat("TableS1 final 已输出:", nrow(s1), "行\n")
print(s1)
