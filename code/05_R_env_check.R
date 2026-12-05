# R 环境体检: 版本 / 库路径 / 包加载 / 关键函数可用性
cat("R version:", R.version.string, "\n")
cat("R.home:", R.home(), "\n")
cat(".libPaths():\n"); print(.libPaths())
cat("R 平台:", R.version$platform, " 架构:", R.version$arch, "\n")

pkgs <- c("survey","dplyr","tidyr","ggplot2","MASS","nnet","pmsampsize",
          "rms","glmnet","pROC","mice","tableone","haven",
          "nhanesA","Matrix","survival","readr","broom","ResourceSelection")
cat("\n== 包加载测试 ==\n")
for (p in pkgs) {
  ok <- tryCatch({ library(p, character.only = TRUE, quietly = TRUE); TRUE },
                 error = function(e) FALSE)
  cat(sprintf("%-18s %s", p, if (ok) "OK" else "FAIL"), "\n")
}

cat("\n== 关键函数抽样 ==\n")
fns <- c("survey::svydesign","rms::lrm","glmnet::cv.glmnet","pROC::roc",
         "mice::mice","pmsampsize::pmsampsize","tableone::svyCreateTableOne",
         "haven::read_xpt","ResourceSelection::hoslem.test")
for (f in fns) {
  ok <- tryCatch({ exists(f, where = asNamespace(strsplit(f,"::")[[1]][1])); TRUE },
                 error = function(e) FALSE)
  cat(sprintf("%-32s %s\n", f, if (ok) "OK" else "MISSING"))
}

# Rtools(源码编译备用)
cat("\nRtools 安装检测:\n")
rt <- Sys.which("Rtools")
cat("Rtools path:", if (nzchar(rt)) rt else "未在 PATH(纯二进制包场景不影响)", "\n")
cat("\n体检完成。\n")
