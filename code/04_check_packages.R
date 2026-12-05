# 环境核查: 列出流水线各模块所需 R 包的安装状态
needed <- c("survey","dplyr","tidyr","ggplot2","MASS","nnet","pmsampsize",
            "rms","glmnet","pROC","mice","tableone","haven",
            "nhanesA","Matrix","survival","readr","broom","ResourceSelection")
ip <- installed.packages()
inst <- rownames(ip)
ver <- rep("-", length(needed))
ok <- needed %in% inst
ver[ok] <- ip[needed[ok], "Version"]
res <- data.frame(package = needed, installed = ok, version = ver,
                  stringsAsFactors = FALSE)
print(res, row.names = FALSE)
cat("\n缺失包:", if(all(res$installed)) "无" else paste(res$package[!res$installed], collapse=", "), "\n")
