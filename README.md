# Temperature and Respiratory Mortality in Brazil (2010-2020)

[![DOI](https://img.shields.io/badge/DOI-10.25824%2Fredu%2F84QZZE-blue)](https://doi.org/10.25824/redu/84QZZE)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

## Overview

This repository contains the R code for the analysis presented in:

> Coelho GC, et al. (2026). **The impact of extreme temperatures on respiratory mortality in Brazil: assessing regional adaptations to different thermal environments.** *PLOS Climate*. [DOI pending]

We analyzed the association between ambient temperature and respiratory mortality across 667 Brazilian municipalities from 2010 to 2020 using Distributed Lag Non-linear Models (DLNM) and random-effects meta-analysis.

## Key Findings

- Temperature-mortality association follows a U-shaped curve with increased risk at both cold and heat extremes
- National Minimum Mortality Temperature (MMT): 22.4°C (95% CI: 21.8-23.0)
- Cold-attributable fraction: 1.71% of respiratory deaths
- Heat-attributable fraction: 1.18% of respiratory deaths
- Clear south-north gradient in MMT reflecting regional climate adaptation

## Data Availability

The complete dataset is available at the UNICAMP Research Data Repository (REDU):

**DOI:** [10.25824/redu/84QZZE](https://doi.org/10.25824/redu/84QZZE)

The dataset includes:
- 2,680,006 daily observations
- 667 municipalities
- 1,106,779 respiratory deaths
- Temperature, humidity, precipitation, and population data

## Repository Structure
```
├── R/
│   ├── 00_utils.R               # Utility functions
│   ├── 01_data_preparation.R    # Data loading and preparation
│   ├── 02_dlnm_stage1.R         # First-stage DLNM models
│   ├── 03_meta_analysis.R       # Second-stage meta-analysis
│   └── 04_figures.R             # Figure generation
├── data/
│   ├── README.md                # Data access instructions
│   └── data_dictionary.csv      # Variable definitions
└── output/
    └── figures/                 # Generated figures
```

## Requirements
```r
# Install required packages
install.packages(c(
  "tidyverse",
  "dlnm",
  "mvmeta", 
  "splines",
  "arrow",
  "patchwork",
  "sf",
  "geobr"
))
```

### R Version
- R >= 4.1.0

### Key Packages
- `dlnm` (>= 2.4.7): Distributed Lag Non-linear Models
- `mvmeta` (>= 1.0.3): Multivariate meta-analysis
- `arrow` (>= 10.0.0): Parquet file support
- `tidyverse` (>= 2.0.0): Data manipulation

## Usage

1. Download the dataset from [REDU](https://doi.org/10.25824/redu/84QZZE)
2. Place the parquet file in the `data/` directory
3. Run scripts in order:
```r
source("R/00_utils.R")
source("R/01_data_preparation.R")
source("R/02_dlnm_stage1.R")
source("R/03_meta_analysis.R")
source("R/04_figures.R")
```

## Methods Summary

### Stage 1: Municipality-level DLNM
- Quasi-Poisson regression with log link
- Natural cubic spline for temperature (3 df) and lag (3 df)
- Maximum lag: 21 days
- Adjustment: seasonal trends (7 df/year), day of week, holidays, humidity

### Stage 2: Meta-analysis
- Random-effects multivariate meta-analysis
- Best Linear Unbiased Prediction (BLUP) for municipality estimates
- Stratification by macroregion

### Attributable Fractions
- Calculated using forward perspective
- Empirical confidence intervals via Monte Carlo simulation

## Citation

If you use this code or data, please cite:
```bibtex
@article{coelho2026temperature,
  title={The impact of extreme temperatures on respiratory mortality in Brazil: 
         assessing regional adaptations to different thermal environments},
  author={Coelho, Guilherme C and others},
  journal={PLOS Climate},
  year={2026},
  doi={pending}
}
```

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Contact

- **Guilherme Coelho** - University of Campinas (UNICAMP)
- Email: [your email]

## Acknowledgments

- Data sources: SIM/DATASUS, INMET, IBGE
- Funding: [FAPESP grant number if applicable]

