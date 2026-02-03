# ============================================================================
# 01_data_preparation.R - Data Loading and Preparation
# Temperature and Respiratory Mortality in Brazil
# ============================================================================
# 
# This script loads the dataset from REDU and prepares it for DLNM analysis.
# 
# Input: data/dataset_temperature_mortality_brazil_2010_2020.parquet
# Output: Prepared data frame ready for analysis
#
# Data source: https://doi.org/10.25824/redu/84QZZE
# ============================================================================

source("R/00_utils.R")

cat("\n============================================\n")
cat("STEP 1: DATA PREPARATION\n
cat("============================================\n\n")

# --- 1. Load Data ---
cat("1.1 Loading dataset from REDU...\n")

data_path <- "data/dataset_temperature_mortality_brazil_2010_2020.parquet"

if (!file.exists(data_path)) {
 stop("Dataset not found. Please download from https://doi.org/10.25824/redu/84QZZE")
}

df <- read_parquet(data_path)

cat("    Rows:", format(nrow(df), big.mark = ","), "\n")
cat("    Columns:", ncol(df), "\n")
cat("    Period:", as.character(min(df$data)), "to", as.character(max(df$data)), "\n")
cat("    Municipalities:", n_distinct(df$cod_mun_6), "\n")

# --- 2. Data Quality Check ---
cat("\n1.2 Data quality assessment...\n")

quality_summary <- df %>%
 group_by(cod_mun_6) %>%
 summarise(
   n_days = n(),
   n_missing_temp = sum(is.na(temp_media)),
   n_missing_deaths = sum(is.na(obitos_resp)),
   total_deaths = sum(obitos_resp, na.rm = TRUE),
   completeness = 1 - (n_missing_temp / n_days),
   .groups = "drop"
 ) %>%
 mutate(
   regiao = get_region(cod_mun_6),
   meets_criteria = completeness >= config$min_completeness & 
                    n_days >= config$min_days &
                    total_deaths >= config$min_deaths
 )

cat("    Municipalities meeting criteria:", sum(quality_summary$meets_criteria), "\n")
cat("    Excluded:", sum(!quality_summary$meets_criteria), "\n")

# --- 3. Filter Eligible Municipalities ---
cat("\n1.3 Filtering eligible municipalities...\n")

eligible_munis <- quality_summary %>%
 filter(meets_criteria) %>%
 pull(cod_mun_6)

df_analysis <- df %>%
 filter(cod_mun_6 %in% eligible_munis) %>%
 mutate(
   regiao = get_region(cod_mun_6),
   time_numeric = as.numeric(data - min(data)),
   year = year(data),
   dow = factor(dow)
 ) %>%
 arrange(cod_mun_6, data)

cat("    Final dataset:", format(nrow(df_analysis), big.mark = ","), "rows\n")
cat("    Municipalities:", n_distinct(df_analysis$cod_mun_6), "\n")
cat("    Total deaths:", format(sum(df_analysis$obitos_resp, na.rm = TRUE), big.mark = ","), "\n")

# --- 4. Calculate Temperature Percentiles ---
cat("\n1.4 Calculating temperature percentiles...\n")

temp_percentiles <- quantile(df_analysis$temp_media, 
                              probs = config$pcts_rr, 
                              na.rm = TRUE)

cat("    Temperature range:", round(min(df_analysis$temp_media, na.rm = TRUE), 1), 
    "to", round(max(df_analysis$temp_media, na.rm = TRUE), 1), "°C\n")
cat("    P1:", round(temp_percentiles["1%"], 1), "°C\n")
cat("    P99:", round(temp_percentiles["99%"], 1), "°C\n")

# --- 5. Descriptive Statistics by Region ---
cat("\n1.5 Descriptive statistics by region...\n")

desc_by_region <- df_analysis %>%
 group_by(regiao) %>%
 summarise(
   n_munis = n_distinct(cod_mun_6),
   total_deaths = sum(obitos_resp, na.rm = TRUE),
   mean_temp = mean(temp_media, na.rm = TRUE),
   sd_temp = sd(temp_media, na.rm = TRUE),
   .groups = "drop"
 )

print(desc_by_region)

# --- Save Prepared Data ---
cat("\n1.6 Saving prepared data...\n")

prepared_data <- list(
 data = df_analysis,
 eligible_munis = eligible_munis,
 quality_summary = quality_summary,
 temp_percentiles = temp_percentiles,
 config = config
)

saveRDS(prepared_data, "output/prepared_data.rds")

cat("\n✓ Data preparation complete\n")
cat("✓ Saved to: output/prepared_data.rds\n")

