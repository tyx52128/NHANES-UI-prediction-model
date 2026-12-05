pkgs <- c("ranger","randomForest","rms","pROC","dplyr","ggplot2")
for (p in pkgs) cat(p, ":", requireNamespace(p, quietly=TRUE), "\n")
proj <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
m6 <- readRDS(file.path(proj,"output/module6_fit.rds"))
cat("fit_rcs class:", class(m6$fit_rcs), "\n")
print(names(m6))
