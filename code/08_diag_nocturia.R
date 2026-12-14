d <- readRDS("C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat/output/merged_deriv_val.rds")
cat("重复列名:", paste(names(d)[duplicated(names(d))], collapse=","), "\n")
cat("KIQ480 出现次数:", sum(names(d)=="KIQ480"), "\n")
x <- d[["KIQ480"]]
cat("class:", class(x), " length:", length(x), "\n")
print(table(x, useNA="ifany"))
for (cc in c("derivation","validation")) {
  y <- x[d$cohort==cc]
  cat(cc, "NA", sum(is.na(y)), "code7", sum(y==7,na.rm=TRUE),
      "code9", sum(y==9,na.rm=TRUE), "\n")
}
