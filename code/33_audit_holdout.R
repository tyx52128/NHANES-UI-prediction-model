# 独立复算: 从原始 P_*.xpt 重走一遍, 与 holdout_prepandemic.rds 落盘值核对
options(stringsAsFactors = FALSE)
suppressPackageStartupMessages({library(dplyr); library(haven); library(pROC)})
root   <- "D:/date/Development and temporal validation/2017-March2020"
outdir <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat/output"
rp <- function(pre) read_xpt(file.path(root, paste0(pre, ".xpt")))
d <- rp("P_DEMO") %>% left_join(rp("P_KIQ_U"),by="SEQN") %>%
  left_join(rp("P_BPQ"),by="SEQN") %>% left_join(rp("P_DIQ"),by="SEQN") %>%
  left_join(rp("P_MCQ"),by="SEQN") %>% left_join(rp("P_DPQ"),by="SEQN") %>%
  left_join(rp("P_BMX"),by="SEQN")
d <- d %>% filter(RIAGENDR==1, RIDAGEYR>=20, RIDSTATR==2, WTMECPRP>0)
na79 <- function(x){x[x %in% c(7,9)]<-NA; x}
d$KIQ005<-na79(d$KIQ005); d$KIQ010<-na79(d$KIQ010)
fs <- function(f) case_when(f==2~1L,f==3~2L,f==4~3L,f==5~4L,TRUE~NA_integer_)
as_ <- function(a) case_when(a==1~1L,a==2~2L,a==3~3L,TRUE~NA_integer_)
d <- d %>% mutate(isi=case_when(KIQ005==1~0L,TRUE~fs(KIQ005)*as_(KIQ010)),
                  ui_modsev=as.integer(isi>=3))
d$BPQ020<-na79(d$BPQ020); d$DIQ010<-na79(d$DIQ010); d$MCQ160F<-na79(d$MCQ160F)
dpq<-grep("^DPQ0[1-9]0$",names(d),value=TRUE); d[dpq]<-lapply(d[dpq],na79)
miss<-rowSums(is.na(d[dpq]))>0; sc<-rowSums(d[dpq],na.rm=TRUE); sc[miss]<-NA
d <- d %>% mutate(hypertension=as.integer(BPQ020==1), diabetes=as.integer(DIQ010==1),
  stroke=as.integer(MCQ160F==1), depression_phq9=as.integer(sc>=10),
  INDFMPIR=pmin(INDFMPIR,5))
d$race<-factor(d$RIDRETH1,1:5,c("Mexican American","Other Hispanic","Non-Hispanic White",
  "Non-Hispanic Black","Other/Multiracial")); d$race<-relevel(d$race,"Non-Hispanic White")
mv<-c("RIDAGEYR","race","INDFMPIR","BMXBMI","hypertension","diabetes","stroke","depression_phq9")
cc<-d[complete.cases(d[,c(mv,"ui_modsev")]),]
m6<-readRDS(file.path(outdir,"module6_fit.rds")); cf<-coef(m6$fit)
X<-model.matrix(m6$fmla,data=cc)[,names(cf),drop=FALSE]
lp<-as.numeric(X%*%cf); p<-plogis(lp); y<-cc$ui_modsev
auc<-as.numeric(auc(roc(y,p,quiet=TRUE)))
g<-glm(y~lp,family=binomial())
sl<-unname(coef(g)[2]); it<-unname(coef(g)[1]); oe<-mean(y)/mean(p)
cat(sprintf("独立复算: n=%d CC事件=%d AUC=%.3f 斜率=%.3f 截距=%.3f O/E=%.3f\n",
  nrow(cc),sum(y==1),auc,sl,it,oe))
h<-readRDS(file.path(outdir,"holdout_prepandemic.rds"))
cat(sprintf("落盘值:   n=%d CC事件=%d AUC=%.3f 斜率=%.3f 截距=%.3f O/E=%.3f\n",
  nrow(h$cc),sum(h$y==1),h$auc["auc"],h$met["slope"],h$met["intercept"],h$met["OE"]))
check <- c(abs(auc-h$auc["auc"])<1e-6, abs(sl-h$met["slope"])<1e-6,
  abs(it-h$met["intercept"])<1e-6, abs(oe-h$met["OE"])<1e-6)
cat("逐项 PASS:", paste(check,collapse=" / "), "\n")
