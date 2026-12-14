# Fig1 样本流程图(修订): 补完整病例桥接、holdout 说明框; 全英文, 黑白兼容
# 输出: output/figures/Fig1_flow.pdf (矢量) 和 .png (600 dpi)
options(stringsAsFactors = FALSE)
library(ggplot2)
proj   <- "C:/Users/Administrator/Doubao/chats/2026-12-05/new-chat"
figdir <- file.path(proj, "output", "figures")
dir.create(figdir, showWarnings = FALSE, recursive = TRUE)

main <- data.frame(
  x = c(0.5, 0.5, 0.5, 0.5, 0.5, 0.26, 0.74),
  w = c(0.30, 0.30, 0.30, 0.30, 0.34, 0.24, 0.24),
  y = c(7.3, 6.3, 5.3, 4.3, 3.3, 2.2, 2.2),
  label = c(
    "NHANES 2007–2018 total sample  n = 59,842",
    "Men  n = 29,629 (excluded females 30,213)",
    "Men aged ≥20 y  n = 16,863 (excluded <20 y 12,766)",
    "MEC examined (with exam weight)  n = 16,180 (excluded 683)",
    "Complete cases  n = 13,147 (excluded 3,033 with missing predictors or outcome)",
    "Derivation complete cases\nn = 6,759 (events 398; cohort n = 8,346, events 467)",
    "Validation complete cases\nn = 6,388 (events 510; cohort n = 7,834, events 610)"))

arrows <- data.frame(
  x0 = c(0.5, 0.5, 0.5, 0.5, 0.38, 0.62),
  y0 = c(6.9, 5.9, 4.9, 3.9, 2.9, 2.9),
  x1 = c(0.5, 0.5, 0.5, 0.5, 0.26, 0.74),
  y1 = c(6.6, 5.6, 4.6, 3.6, 2.5, 2.5))

holdout_label <- paste0("Supplementary holdout (2017–March 2020 pooled sample)\n",
  "4,135 men (409 events); complete cases 3,280 (328 events)\n",
  "Evaluated separately; not used for model fitting or variable selection.")

p1 <- ggplot(main, aes(x, y)) +
  geom_rect(aes(xmin = x - w, xmax = x + w, ymin = y - 0.32, ymax = y + 0.32),
            fill = "grey92", colour = "grey30", linewidth = 0.6, show.legend = FALSE) +
  geom_text(aes(label = label), size = 2.7, lineheight = 1.15) +
  annotate("rect", xmin = 0.07, xmax = 0.93, ymin = 0.62, ymax = 1.42,
           fill = "white", colour = "grey30", linewidth = 0.6, linetype = "dashed") +
  annotate("text", x = 0.5, y = 1.02, label = holdout_label,
           size = 2.5, lineheight = 1.2, hjust = 0.5) +
  geom_segment(data = arrows, aes(x = x0, y = y0, xend = x1, yend = y1),
               arrow = arrow(length = unit(0.12, "cm")),
               colour = "grey30", linewidth = 0.6) +
  annotate("text", x = 0.5, y = 0.22, hjust = 0.5, size = 2.3, lineheight = 1.2,
           label = paste0("Men aged 20–39 were included in model development but are outside the ",
             "model's clinical deployment range (see the ≥40 restricted sensitivity model).")) +
  xlim(0, 1) + ylim(0.05, 7.8) +
  theme_void(base_family = "sans") +
  theme(text = element_text(family = "sans"))

ggsave(file.path(figdir, "Fig1_flow.pdf"), p1, width = 7, height = 8.5, device = cairo_pdf)
ggsave(file.path(figdir, "Fig1_flow.png"), p1, width = 7, height = 8.5, dpi = 600)
cat("Fig1 已重绘\n")
