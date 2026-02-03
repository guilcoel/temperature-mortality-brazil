# ============================================================================
# 04_figures.R - Figure Generation
# Temperature and Respiratory Mortality in Brazil
# ============================================================================
#
# This script generates publication-ready figures.
#
# Input: output/meta_results.rds
# Output: output/figures/Fig1.tif, Fig2.tif, Fig3.tif
# ============================================================================

source("R/00_utils.R")
library(patchwork)

cat("\n============================================\n")
cat("STEP 4: FIGURE GENERATION\n")
cat("============================================\n\n")

# --- 1. Load Results ---
cat("4.1 Loading results...\n")

meta <- readRDS("output/meta_results.rds")

# --- 2. Color Palette ---
region_colors <- c(
 "South" = "#8B5CF6",
 "Southeast" = "#10B981",
 "Central-West" = "#EC4899",
 "Northeast" = "#F59E0B",
 "North" = "#06B6D4"
)

region_order <- c("South", "Southeast", "Central-West", "Northeast", "North")

# --- 3. Figure 2: Exposure-Response Curves ---
cat("4.2 Generating Figure 2 (exposure-response curves)...\n")

# Panel A: National curve
curve_national <- meta$national$curve
mmt_national <- meta$national$mmt

panel_a <- ggplot(curve_national, aes(x = temp)) +
 geom_ribbon(aes(ymin = RR_low, ymax = RR_high), fill = "#10B981", alpha = 0.25) +
 geom_line(aes(y = RR), color = "#047857", linewidth = 1.2) +
 geom_hline(yintercept = 1, linetype = "dashed", color = "gray50") +
 geom_vline(xintercept = mmt_national, linetype = "dotted", color = "gray40") +
 scale_x_continuous(breaks = seq(5, 35, 5)) +
 scale_y_continuous(breaks = seq(1, 2.5, 0.25)) +
 labs(
   title = "A) National exposure-response association",
   x = "Temperature (°C)",
   y = "Relative Risk (RR)"
 ) +
 theme_minimal(base_size = 10) +
 theme(
   plot.title = element_text(face = "bold", size = 11),
   panel.grid.minor = element_blank()
 )

# Panel B: Regional curves (faceted)
curves_regional <- meta$regional$curves %>%
 mutate(
   region_en = translate_region(regiao),
   region_en = factor(region_en, levels = region_order)
 )

mmt_regional <- meta$regional$mmt %>%
 mutate(
   region_en = translate_region(regiao),
   region_en = factor(region_en, levels = region_order)
 )

panel_b <- ggplot(curves_regional, aes(x = temp)) +
 geom_ribbon(aes(ymin = RR_low, ymax = RR_high, fill = region_en), alpha = 0.2) +
 geom_line(aes(y = RR, color = region_en), linewidth = 1) +
 geom_hline(yintercept = 1, linetype = "dashed", color = "gray50") +
 geom_point(data = mmt_regional, aes(x = MMT, y = 1, color = region_en),
            shape = 17, size = 2.5) +
 facet_wrap(~region_en, nrow = 1) +
 scale_color_manual(values = region_colors) +
 scale_fill_manual(values = region_colors) +
 scale_x_continuous(breaks = seq(5, 35, 10)) +
 labs(
   title = "B) Regional exposure-response associations",
   subtitle = "Triangles = regional MMT; ordered South to North",
   x = "Temperature (°C)",
   y = "Relative Risk (RR)"
 ) +
 theme_minimal(base_size = 10) +
 theme(
   legend.position = "none",
   plot.title = element_text(face = "bold", size = 11),
   strip.text = element_text(face = "bold"),
   panel.grid.minor = element_blank()
 )

# Combine
fig2 <- panel_a / panel_b + plot_layout(heights = c(1.2, 1))

# Save
ggsave("output/figures/Fig2.tif", fig2, 
      width = 183, height = 200, units = "mm", dpi = 300, compression = "lzw")

cat("    Saved: output/figures/Fig2.tif\n")

# --- 4. Summary ---
cat("\n✓ Figure generation complete\n")
cat("\nFigures saved to output/figures/\n")

