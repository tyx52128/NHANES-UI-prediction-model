proj <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
m6 <- readRDS(file.path(proj,"output/module6_fit.rds"))
cc <- m6$cc
print(sapply(cc[,c("RIDAGEYR","INDFMPIR","BMXBMI","hypertension","diabetes","stroke","depression_phq9","ui_modsev")], class))
print(levels(cc$race))
cat("formula:", deparse(m6$fmla), "\n")
