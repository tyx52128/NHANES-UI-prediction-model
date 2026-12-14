# =============================================================================
# Fig. 2 nomogram (ggplot rendering) — fixes categorical race label crowding
# Point scales are extracted from the rms nomogram object; no in-figure title.
# Output: output/figures/Fig2_nomogram.pdf (vector) and .png (600 dpi)
# =============================================================================
options(stringsAsFactors = FALSE)
suppressPackageStartupMessages({ library(ggplot2); library(rms) })

proj   <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
outdir <- file.path(proj, "output"); figdir <- file.path(outdir, "figures")
dir.create(figdir, showWarnings = FALSE, recursive = TRUE)
nom <- readRDS(file.path(outdir, "nomogram_object.rds"))

rows <- data.frame(
  label = c("Points", "Age (years)", "Race/Ethnicity", "PIR", "BMI (kg/m²)",
            "Hypertension", "Diabetes", "Stroke", "Depression (PHQ-9≥10)",
            "Total Points", "Probability"),
  y = 10:0, stringsAsFactors = FALSE)

age <- data.frame(x = nom$RIDAGEYR$points, lab = as.character(nom$RIDAGEYR$RIDAGEYR), y = 9)
pir_all <- data.frame(x = nom$INDFMPIR$points, lab = as.character(nom$INDFMPIR$INDFMPIR), y = 7)
pir <- pir_all[nom$INDFMPIR$INDFMPIR %in% c(0, 5), ]
bmi <- data.frame(x = nom$BMXBMI$points,  lab = as.character(nom$BMXBMI$BMXBMI),  y = 6)
bin_axis <- function(el, y) data.frame(x = nom[[el]]$points,
                                       lab = as.character(nom[[el]][[el]]), y = y)
htn <- bin_axis("hypertension", 5)
dm  <- bin_axis("diabetes", 4)
st  <- bin_axis("stroke", 3)
dep <- bin_axis("depression_phq9", 2)

race_lab <- c("Non-Hispanic White" = "NHW (ref)", "Mexican American" = "MA",
              "Other Hispanic" = "OH", "Non-Hispanic Black" = "NHB",
              "Other/Multiracial" = "Other")
race_yoff <- c("Non-Hispanic White" = -0.55, "Mexican American" = -0.18,
               "Other Hispanic" = 0.55, "Non-Hispanic Black" = 0.18,
               "Other/Multiracial" = 0.55)
race_hjust <- c("Non-Hispanic White" = 0, "Mexican American" = 1,
               "Other Hispanic" = 0, "Non-Hispanic Black" = 0,
               "Other/Multiracial" = 0)
race <- data.frame(x = nom$race$points,
                   lab = race_lab[nom$race$race], y = 8,
                   yoff = race_yoff[nom$race$race],
                   hjust = race_hjust[nom$race$race])
race_lead <- data.frame(x = race$x, xend = race$x, y = 8,
                        yend = 8 + race$yoff - 0.025 * sign(race$yoff))

tp  <- data.frame(x = nom$total.points$x, lab = as.character(nom$total.points$x), y = 1)
pr  <- data.frame(x = nom$Probability$x,  lab = nom$Probability$fat,            y = 0)
pts <- data.frame(x = seq(0, 100, 10),  lab = as.character(seq(0, 100, 10)),   y = 10)

seg <- function(d, y) data.frame(xmin = min(d$x), xmax = max(d$x), y = y)
segs <- rbind(
  data.frame(xmin = 0, xmax = 100, y = 10),
  seg(age, 9), seg(race, 8), seg(pir, 7), seg(bmi, 6),
  seg(htn, 5), seg(dm, 4), seg(st, 3), seg(dep, 2),
  data.frame(xmin = 0, xmax = 200, y = 1))

tick <- function(d) data.frame(x = d$x, xend = d$x, y = d$y - 0.08, yend = d$y + 0.08)
ticks <- do.call(rbind, lapply(list(pts, age, race, pir, bmi, htn, dm, st, dep, tp), tick))

p <- ggplot() +
  geom_segment(data = segs, aes(x = xmin, xend = xmax, y = y, yend = y),
               colour = "grey30", linewidth = 0.4) +
  geom_segment(data = ticks, aes(x = x, xend = xend, y = y, yend = yend),
               colour = "grey30", linewidth = 0.4) +
  geom_text(data = pts,  aes(x = x, y = y, label = lab), vjust = -0.6, size = 2.6) +
  geom_text(data = age,  aes(x = x, y = y, label = lab), vjust = 1.6,  size = 2.6) +
  geom_text(data = pir,  aes(x = x, y = y, label = lab), vjust = 1.6,  size = 2.6) +
  geom_text(data = bmi,  aes(x = x, y = y, label = lab), vjust = 1.6,  size = 2.6) +
  geom_segment(data = race_lead, aes(x = x, xend = xend, y = y, yend = yend),
               colour = "grey30", linewidth = 0.3) +
  geom_text(data = race, aes(x = x, y = y + yoff, label = lab, hjust = hjust), size = 2.4) +
  geom_text(data = htn, aes(x = x, y = y, label = lab,
             vjust = ifelse(lab == "1", -0.6, 1.6)), size = 2.6) +
  geom_text(data = dm, aes(x = x + ifelse(lab == "1", 0.6, 0), y = y, label = lab,
             vjust = ifelse(lab == "1", -0.6, 1.6), hjust = ifelse(lab == "1", 0, 0.5)), size = 2.6) +
  geom_text(data = st, aes(x = x, y = y, label = lab,
             vjust = ifelse(lab == "1", -0.6, 1.6)), size = 2.6) +
  geom_text(data = dep, aes(x = x, y = y, label = lab,
             vjust = ifelse(lab == "1", -0.6, 1.6)), size = 2.6) +
  geom_text(data = tp,   aes(x = x, y = y, label = lab), vjust = 1.6,  size = 2.6) +
  geom_text(data = pr,   aes(x = x, y = y, label = lab), vjust = 1.6,  size = 2.6) +
  scale_x_continuous(limits = c(0, 205), breaks = NULL) +
  scale_y_continuous(limits = c(-1.0, 11.0), breaks = rows$y, labels = rows$label) +
  theme_bw(base_size = 11, base_family = "sans") +
  theme(axis.title = element_blank(), panel.grid = element_blank(),
        panel.border = element_blank(), axis.line = element_blank(),
        axis.ticks.y = element_blank(), axis.text.y = element_text(size = 10.5, colour = "black"),
        axis.text.x = element_blank(), plot.margin = margin(8, 12, 8, 12))

ggsave(file.path(figdir, "Fig2_nomogram.pdf"), p, width = 11, height = 7, device = cairo_pdf)
ggsave(file.path(figdir, "Fig2_nomogram.png"), p, width = 11, height = 7, dpi = 600)
cat("Fig. 2 ggplot nomogram written to:", figdir, "\n")
