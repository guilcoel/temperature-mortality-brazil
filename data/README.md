# Data Access

## Primary Dataset

The complete dataset is available at the UNICAMP Research Data Repository (REDU):

**DOI:** [10.25824/redu/84QZZE](https://doi.org/10.25824/redu/84QZZE)

### Files Available at REDU:
- `dataset_temperature_mortality_brazil_2010_2020.parquet` - Complete daily dataset
- `dataset_temperature_mortality_brazil_2010_2020.csv.gz` - CSV format (compressed)
- `summary_by_municipality.csv` - Aggregated statistics
- `data_dictionary.csv` - Variable definitions

### How to Download:
1. Visit https://doi.org/10.25824/redu/84QZZE
2. Download the parquet file
3. Place it in this `data/` directory
4. Run the analysis scripts

## Data Dictionary

See `data_dictionary.csv` in this directory for complete variable definitions.

### Key Variables:
| Variable | Description |
|----------|-------------|
| cod_mun_6 | IBGE municipality code (6 digits) |
| data | Date (YYYY-MM-DD) |
| obitos_resp | Daily respiratory deaths (ICD-10: J00-J99) |
| temp_media | Daily mean temperature (°C) |
| umidade | Relative humidity (%) |
| populacao | Annual population estimate |

## Data Sources

- **Mortality:** Sistema de Informações sobre Mortalidade (SIM/DATASUS)
- **Temperature:** Instituto Nacional de Meteorologia (INMET)
- **Population:** Instituto Brasileiro de Geografia e Estatística (IBGE)

