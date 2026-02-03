# ============================================================================
# 00_utils.R - Utility Functions
# Temperature and Respiratory Mortality in Brazil
# ============================================================================

# --- Required Packages ---
required_packages <- c(
 "tidyverse", "dlnm", "mvmeta", "splines", "arrow", "patchwork", "lubridate"
)

for (pkg in required_packages) {
 if (!requireNamespace(pkg, quietly = TRUE)) {
   install.packages(pkg)
 }
 library(pkg, character.only = TRUE)
}

# --- Configuration ---
config <- list(
 # DLNM parameters
 lag_max = 21,
 df_var = 3,
 df_lag = 3,
 df_time_per_year = 7,
 
 # Temperature percentiles for RR extraction
 pcts_rr = c(0.01, 0.05, 0.10, 0.90, 0.95, 0.99),
 
 # Minimum data requirements
 min_days = 730,        # 2 years
 min_deaths = 100,
 min_completeness = 0.80
)

# --- Helper Functions ---

#' Calculate Attributable Fraction
#' @param rr Relative risk
#' @return Attributable fraction as proportion
calc_af <- function(rr) {
 (rr - 1) / rr
}

#' Find Minimum Mortality Temperature (MMT)
#' @param pred crosspred object from dlnm
#' @return Temperature at minimum RR
find_mmt <- function(pred) {
 pred$predvar[which.min(pred$allRRfit)]
}

#' Extract coefficients and vcov from DLNM model
#' @param model GLM model with crossbasis
#' @param cb Crossbasis object
#' @return List with coef and vcov
extract_coef_vcov <- function(model, cb) {
 # Get indices for crossbasis terms
 ind <- grep("cb", names(coef(model)))
 
 list(
   coef = coef(model)[ind],
   vcov = vcov(model)[ind, ind]
 )
}

#' Region lookup based on municipality code
#' @param code Municipality code (6 or 7 digits)
#' @return Region name
get_region <- function(code) {
 first_digit <- substr(as.character(code), 1, 1)
 case_when(
   first_digit == "1" ~ "Norte",
   first_digit == "2" ~ "Nordeste", 
   first_digit == "3" ~ "Sudeste",
   first_digit == "4" ~ "Sul",
   first_digit == "5" ~ "Centro-Oeste",
   TRUE ~ NA_character_
 )
}

#' Translate region names to English
#' @param regiao Region name in Portuguese
#' @return Region name in English
translate_region <- function(regiao) {
 recode(regiao,
   "Norte" = "North",
   "Nordeste" = "Northeast",
   "Sudeste" = "Southeast", 
   "Sul" = "South",
   "Centro-Oeste" = "Central-West"
 )
}

cat("✓ Utility functions loaded\n")
cat("✓ Configuration set: lag_max =", config$lag_max, ", df_var =", config$df_var, "\n")

