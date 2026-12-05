# 07_crosscheck_quantile.R —— 自写加权分位数 vs survey::svyquantile
library(survey)
dat <- readRDS("C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat/output/merged_deriv_val.rds")
dat$wt <- dat$WTMEC2YR/3
des <- svydesign(ids=~SDMVPSU, strata=~SDMVSTRA, nest=TRUE, weights=~wt, data=dat)

wquant <- function(x, w, q) { ok <- !is.na(x) & !is.na(w); o <- order(x[ok])
  xx <- x[ok][o]; ww <- w[ok][o]; cw <- cumsum(ww)/sum(ww); xx[which(cw >= q)[1]] }

for (cc in c("derivation","validation")) {
  dd <- dat[dat$cohort==cc, ]
  cat("\n==", cc, "==\n")
  for (v in c("INDFMPIR","BMXBMI","KIQ480","RIDAGEYR")) {
    x <- dd[[v]]; ok <- !is.na(x)
    sq <- svyquantile(as.formula(paste0("~",v)), design=subset(des, cohort==cc), quantiles=c(.25,.5,.75), na.rm=TRUE)[[1]]
    cat(sprintf("%s  helper Q25/med/Q75=%.2f/%.2f/%.2f   svyQ25/med/Q75=%.2f/%.2f/%.2f\n", v,
      wquant(x, dd$wt, .25), wquant(x, dd$wt, .5), wquant(x, dd$wt, .75),
      sq[1], sq[2], sq[3]))
  }
}
