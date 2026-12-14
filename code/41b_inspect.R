options(stringsAsFactors = FALSE)
library(rms)
outdir <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat/output"
nom <- readRDS(file.path(outdir, "nomogram_object.rds"))
cat("=== class ===\n"); print(class(nom))
for (nm in c("RIDAGEYR", "race", "INDFMPIR", "BMXBMI", "hypertension", "Probability")) {
  cat("\n=== ", nm, " ===\n", sep = "")
  str(nom[[nm]], max.level = 2)
}
