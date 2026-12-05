options(stringsAsFactors = FALSE)
library(dplyr); library(rms)
proj <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
outdir <- file.path(proj, "output")
dat <- readRDS(file.path(outdir, "merged_deriv_val.rds"))
dat$race <- factor(dat$RIDRETH1, levels = 1:5,
  labels = c("Mexican American", "Other Hispanic", "Non-Hispanic White",
             "Non-Hispanic Black", "Other/Multiracial"))
dat$race <- relevel(dat$race, ref = "Non-Hispanic White")
deriv <- dat %>% filter(cohort == "derivation")
m6 <- readRDS(file.path(outdir, "module6_fit.rds"))
cc <- m6$cc
model_vars <- c("RIDAGEYR", "race", "INDFMPIR", "BMXBMI", "hypertension",
                "diabetes", "stroke", "depression_phq9")
cc_slim <- cc[, c("ui_modsev", model_vars)]
dd <- datadist(cc_slim); options(datadist = "dd")
lrm_fit <- lrm(ui_modsev ~ RIDAGEYR + race + INDFMPIR + BMXBMI +
                 hypertension + diabetes + stroke + depression_phq9,
               data = cc_slim, x = TRUE, y = TRUE)
nom <- nomogram(lrm_fit, fun = plogis, funlabel = "Probability", lp = FALSE,
                fun.at = c(0.02, 0.03, 0.04, 0.05, 0.075, 0.10, 0.125, 0.15, 0.20, 0.25, 0.30, 0.40), abbrev = FALSE)
cat("=== names(nom) ===\n"); print(names(nom))
cat("=== str(nom$points) ===\n"); str(nom$points, max.level = 2)
cat("=== nom$xfrac ===\n"); print(nom$xfrac)
saveRDS(nom, file.path(outdir, "nomogram_object.rds"))
