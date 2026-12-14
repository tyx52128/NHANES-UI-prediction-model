options(stringsAsFactors = FALSE)
library(rms)
outdir <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat/output"
nom <- readRDS(file.path(outdir, "nomogram_object.rds"))
str(nom$total.points, max.level = 2)
cat("\n=== probability ===\n"); print(nom$Probability)
