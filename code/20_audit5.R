proj <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
m6 <- readRDS(file.path(proj,"output/module6_fit.rds"))
cat("names:", paste(names(m6), collapse=", "), "\n")
str(m6$cv, max.level=1)
cat("lambda.min=", m6$cv$lambda.min, "\n")
cat("sel_base:", paste(m6$sel_base, collapse=", "), "\n")
