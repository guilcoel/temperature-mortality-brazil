# ============================================================================
# 03_meta_analysis.R - Second-Stage Meta-Analysis
# Temperature and Respiratory Mortality in Brazil
# ============================================================================
#
# This script performs multivariate random-effects meta-analysis
# to pool municipality-specific estimates.
#
# Input: output/stage1_results.rds
# Output: output/meta_results.rds
# ============================================================================

source("R/00_utils.R")

cat("\n============================================\n")
cat("STEP 3: META-ANALYSIS\n")
cat("============================================\n\n")

# --- 1. Load Stage 1 Results ---
cat("3.1 Loading stage 1 results...\n")

stage1 <- readRDS("output/stage1_results.rds")

coef_matrix <- do.call(rbind, stage1$coef)
vcov_list <- stage1$vcov
info <- stage1$info

cat("    Municipalities:", nrow(coef_matrix), "\n")
cat("    Coefficients per model:", ncol(coef_matrix), "\n")

# --- 2. National Meta-Analysis ---
cat("\n3.2 Running national meta-analysis...\n")

meta_national <- mvmeta(
 coef_matrix,
 vcov_list,
 method = "reml"
)

cat("    Converged:", meta_national$converged, "\n")
cat("    I² (heterogeneity):", round(100 * (1 - meta_national$df.residual / meta_national$df.model), 1), "%\n")

# --- 3. Generate National Curve ---
cat("\n3.3 Generating national exposure-response curve...\n")

# Recreate basis for predictions
cb_pred <- crossbasis(
 stage1$temp_grid,
 lag = stage1$config$lag_max,
 argvar = list(fun = "ns", knots = stage1$knots_var, Bound = stage1$temp_range),
 arglag = list(fun = "ns", knots = stage1$knots_lag)
)

# Predict using pooled coefficients
cp_national <- crosspred(
 cb_pred,
 coef = coef(meta_national),
 vcov = vcov(meta_national),
 model.link = "log",
 at = stage1$temp_grid,
 cen = 22  # Preliminary centering
)

# Find MMT
mmt_national <- find_mmt(cp_national)
cat("    National MMT:", round(mmt_national, 1), "°C\n")

# Re-center at MMT
cp_national <- crosspred(
 cb_pred,
 coef = coef(meta_national),
 vcov = vcov(meta_national),
 model.link = "log",
 at = stage1$temp_grid,
 cen = mmt_national
)

# --- 4. Regional Meta-Analysis ---
cat("\n3.4 Running regional meta-analyses...\n")

regions <- unique(info$regiao)
meta_regional <- list()
curves_regional <- list()
mmt_regional <- tibble()

for (reg in regions) {
 
 # Get municipalities in region
 munis_reg <- info %>% filter(regiao == reg) %>% pull(cod_mun_6) %>% as.character()
 
 if (length(munis_reg) < 3) next
 
 # Subset coefficients
 coef_reg <- coef_matrix[rownames(coef_matrix) %in% munis_reg, , drop = FALSE]
 vcov_reg <- vcov_list[names(vcov_list) %in% munis_reg]
 
 # Fit meta-analysis
 tryCatch({
   meta_reg <- mvmeta(coef_reg, vcov_reg, method = "reml")
   
   if (meta_reg$converged) {
     meta_regional[[reg]] <- meta_reg
     
     # Generate curve
     cp_reg <- crosspred(
       cb_pred,
       coef = coef(meta_reg),
       vcov = vcov(meta_reg),
       model.link = "log",
       at = stage1$temp_grid,
       cen = 22
     )
     
     mmt_reg <- find_mmt(cp_reg)
     
     # Re-center
     cp_reg <- crosspred(
       cb_pred,
       coef = coef(meta_reg),
       vcov = vcov(meta_reg),
       model.link = "log",
       at = stage1$temp_grid,
       cen = mmt_reg
     )
     
     curves_regional[[reg]] <- tibble(
       regiao = reg,
       temp = stage1$temp_grid,
       RR = cp_reg$allRRfit,
       RR_low = cp_reg$allRRlow,
       RR_high = cp_reg$allRRhigh
     )
     
     mmt_regional <- bind_rows(mmt_regional, tibble(
       regiao = reg,
       MMT = mmt_reg,
       n_munis = length(munis_reg)
     ))
     
     cat("   ", reg, ": MMT =", round(mmt_reg, 1), "°C (n =", length(munis_reg), ")\n")
   }
 }, error = function(e) {
   cat("    Error in", reg, "\n")
 })
}

# --- 5. Calculate Attributable Fractions ---
cat("\n3.5 Calculating attributable fractions...\n")

# Extract RRs at reference temperatures
rr_cold <- cp_national$allRRfit[which.min(abs(stage1$temp_grid - quantile(stage1$temp_grid, 0.01)))]
rr_heat <- cp_national$allRRfit[which.min(abs(stage1$temp_grid - quantile(stage1$temp_grid, 0.99)))]

af_cold <- calc_af(rr_cold)
af_heat <- calc_af(rr_heat)

cat("    RR at P1 (cold):", round(rr_cold, 2), "-> AF =", round(100 * af_cold, 2), "%\n")
cat("    RR at P99 (heat):", round(rr_heat, 2), "-> AF =", round(100 * af_heat, 2), "%\n")

# --- 6. Save Results ---
cat("\n3.6 Saving meta-analysis results...\n")

meta_results <- list(
 national = list(
   meta = meta_national,
   curve = tibble(
     temp = stage1$temp_grid,
     RR = cp_national$allRRfit,
     RR_low = cp_national$allRRlow,
     RR_high = cp_national$allRRhigh
   ),
   mmt = mmt_national
 ),
 regional = list(
   meta = meta_regional,
   curves = bind_rows(curves_regional),
   mmt = mmt_regional
 ),
 attributable = tibble(
   metric = c("Cold (P1)", "Heat (P99)"),
   RR = c(rr_cold, rr_heat),
   AF_pct = c(af_cold * 100, af_heat * 100)
 )
)

saveRDS(meta_results, "output/meta_results.rds")

cat("\n✓ Meta-analysis complete\n")
cat("✓ Saved to: output/meta_results.rds\n")

