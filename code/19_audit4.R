proj <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
m6 <- readRDS(file.path(proj,"output/module6_fit.rds"))
cat("lambda.min=", m6$cv$lambda.min, "\n")
cat("nonzero:", paste(colnames(m6$sel_base), collapse=", "), "\n")
mo <- readRDS(file.path(proj,"output/module_optimism.rds"))
print(mo)
m7 <- readRDS(file.path(proj,"output/module7_val.rds"))
cat("val AUC CI:", m7$auc_ci, " Brier:", m7$brier, " slope:", m7$cal_slope, " int:", m7$cal_intercept, "\n")
