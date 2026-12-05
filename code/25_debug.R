proj <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
r <- readRDS(file.path(proj,"output/opt_results.rds"))
print(r$ladder)
cat("str AUC_deriv:\n"); str(r$ladder$AUC_deriv)
