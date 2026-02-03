# ============================================================================
# 02_dlnm_stage1.R - First-Stage DLNM Analysis
# Temperature and Respiratory Mortality in Brazil
# ============================================================================
#
# This script fits municipality-specific DLNM models and extracts
# coefficients for second-stage meta-analysis.
#
# Input: output/prepared_data.rds
# Output: output/stage1_results.rds
# ============================================================================

source("R/00_utils.R")

cat("\n============================================\n")
cat("STEP 2: FIRST-STAGE DLNM ANALYSIS\n")
cat("============================================\n\n")

# --- 1. Load Prepared Data ---
cat("2.1 Loading prepared data...\n")

prepared <- readRDS("output/prepared_data.rds")
df <- prepared$data
config <- prepared$config
temp_pcts <- prepared$temp_percentiles

municipalities <- unique(df$cod_mun_6)
n_munis <- length(municipalities)

cat("    Municipalities to analyze:", n_munis, "\n")

# --- 2. Define Cross-basis Parameters ---
cat("\n2.2 Setting up cross-basis...\n")

# Temperature range for predictions
temp_range <- range(df$temp_media, na.rm = TRUE)
temp_grid <- seq(temp_range[1], temp_range[2], length.out = 200)

# Knot positions (based on percentiles)
knots_var <- quantile(df$temp_media, probs = c(0.10, 0.75, 0.90), na.rm = TRUE)
knots_lag <- logknots(config$lag_max, nk = 3)

cat("    Temperature knots:", paste(round(knots_var, 1), collapse = ", "), "°C\n")
cat("    Lag knots:", paste(round(knots_lag, 1), collapse = ", "), "days\n")

# --- 3. Fit Models by Municipality ---
cat("\n2.3 Fitting DLNM models...\n")
cat("    This may take several hours...\n\n")

# Storage for results
coef_list <- list()
vcov_list <- list()
info_list <- list()

pb <- txtProgressBar(min = 0, max = n_munis, style = 3)

for (i in seq_along(municipalities)) {
 
 muni <- municipalities[i]
 
 # Subset data
 data_muni <- df %>% filter(cod_mun_6 == muni)
 
 # Skip if insufficient data
 if (nrow(data_muni) < config$min_days) {
   setTxtProgressBar(pb, i)
   next
 }
 
 tryCatch({
   # Years of data for seasonal adjustment
   n_years <- as.numeric(diff(range(data_muni$data))) / 365.25
   df_time <- round(config$df_time_per_year * n_years)
   
   # Create cross-basis
   cb <- crossbasis(
     data_muni$temp_media,
     lag = config$lag_max,
     argvar = list(fun = "ns", knots = knots_var, Bound = temp_range),
     arglag = list(fun = "ns", knots = knots_lag)
   )
   
   # Fit model
   model <- glm(
     obitos_resp ~ cb + 
       ns(time_numeric, df = df_time) + 
       dow + 
       holiday +
       ns(umidade, df = 3),
     family = quasipoisson(link = "log"),
     data = data_muni
   )
   
   # Check convergence
   if (!model$converged) {
     setTxtProgressBar(pb, i)
     next
   }
   
   # Extract coefficients
   extracted <- extract_coef_vcov(model, cb)
   
   coef_list[[as.character(muni)]] <- extracted$coef
   vcov_list[[as.character(muni)]] <- extracted$vcov
   
   info_list[[as.character(muni)]] <- tibble(
     cod_mun_6 = muni,
     regiao = unique(data_muni$regiao),
     n_obs = nrow(data_muni),
     n_deaths = sum(data_muni$obitos_resp, na.rm = TRUE),
     converged = TRUE,
     dispersion = summary(model)$dispersion
   )
   
 }, error = function(e) {
   # Silent error handling
 })
 
 setTxtProgressBar(pb, i)
}

close(pb)

# --- 4. Compile Results ---
cat("\n\n2.4 Compiling results...\n")

info_df <- bind_rows(info_list)

cat("    Models converged:", nrow(info_df), "/", n_munis, "\n")
cat("    Success rate:", round(100 * nrow(info_df) / n_munis, 1), "%\n")

# By region
cat("\n    By region:\n")
info_df %>%
 group_by(regiao) %>%
 summarise(n = n(), deaths = sum(n_deaths)) %>%
 print()

# --- 5. Save Results ---
cat("\n2.5 Saving stage 1 results...\n")

stage1_results <- list(
 coef = coef_list,
 vcov = vcov_list,
 info = info_df,
 knots_var = knots_var,
 knots_lag = knots_lag,
 temp_range = temp_range,
 temp_grid = temp_grid,
 config = config
)

saveRDS(stage1_results, "output/stage1_results.rds")

cat("\n✓ Stage 1 complete\n")
cat("✓ Saved to: output/stage1_results.rds\n")

