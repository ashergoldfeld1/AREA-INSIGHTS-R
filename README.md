# Area Insights R & Python Data Preparation Repository

This repository contains R and Python scripts for preparing, processing, and quality assuring data for the Ofsted: explore an area platform. It handles data from multiple sources including education statistics, health data, deprivation indices, and geographical boundaries.

## Overview

The repository provides:
- **R scripts** for data preparation and statistical analysis
- **Python scripts** for web scraping and automated data collection
- **Helper functions** for common data processing tasks
- **Quality assurance tools** for data validation and reporting
- **Database integration** for uploading prepared datasets

## Table of Contents

- [Requirements](#requirements)
- [Installation](#installation)
- [Repository Structure](#repository-structure)
- [R Data Preparation Scripts](#r-data-preparation-scripts)
- [Python Scripts](#python-scripts)
- [Helper Functions](#helper-functions)
- [Quality Assurance](#quality-assurance)
- [Usage](#usage)
- [Contributing](#contributing)
- [Detailed documentation](#detailed-documentation)

## Requirements

### R Environment
- R version 4.4.0 or higher
- renv for package management
- ODBC driver for database connectivity

### Python Environment
- Python 3.x
- Virtual environment (recommended)

## Installation

### R Setup

1. Open an R terminal and set the working directory to this repository
2. Load renv with `source(".Rprofile")` - this will install renv if needed
3. Restore the package environment with `renv::restore()`
4. Restart R if prompted

### Python Setup

1. Navigate to the `python` directory
2. Create a virtual environment:
   ```bash
   python -m venv env
   ```
3. Activate the virtual environment:
   ```bash
   source env\Scripts\activate
   ```
4. Install required packages:
   ```bash
   python -m pip install -r requirements.txt
   ```

### Note on using _renv_

_renv_ tracks the packages used and installs them into the `renv` directory. These are ignored by Git via `renv/.gitignore`.

If you switch to a different branch without this .gitignore file, the package files will appear ready to be staged. You can delete these files safely as they can be installed again with `renv::restore()`.

## Repository Structure

```
AREA-INSIGHTS-R/
├── archive                  # Old codes we may want to keep
├── data/                   # Input data files
├── helpers/                 # Shared helper functions
│   ├── helper_functions.R  # General R helper functions
│   ├── prep_data_functions.R  # Data preparation utilities
│   ├── prep_data_functions_sql.R  # SQL/database functions
│   ├── qa_functions.R      # Quality assurance functions
│   └── constants.R         # Constant values and configurations
├── output/                 # Generated output files
├── python/                  # Python scripts and utilities
│   ├── dcs_web_scraping/   # Web scraping for DCS data
│   └── check_status/       # Database status checking script
├── R_data_prep_scripts/     # Main R data preparation scripts
├── review_docs/           # Documentation and review materials
├── tests/                  # Test suites
└── qa_database_report.Rmd # QA reporting template
```

## R Data Preparation Scripts

The `R_data_prep_scripts` directory contains scripts for preparing various datasets:

### Early years data
- `prepare_funded_early_education_pub.R` - Funded early education statistics
- `prepare_EY_obesity_data.R` - Early years obesity data
- `prepare_ey_oral_data.R` - Early years oral health data

### Education &fes data
- `prepare_attainment_data.r` - Pupil attainment data
- `prepare_dfe_spc_data.R` - Schools, pupils and their characteristics data
- `prepare_dfe_spc_data_cross_border_movement.R` - Cross-border pupil movement data
- `prepare_ehcp_data.R` - Education, Health and Care Plans data
- `prepare_ehe_data.R` - Electively Home Educated children data
- `prepare_exclusions_suspensions_data.R` - Exclusions and suspensions data
- `prepare_fes_destinations_data.R` - Further education destinations
- `prepare_fes_neet_data.R` - NEET (Not in Education, Employment, or Training) data
- `prepare_pupil_attendance_data_auto.R` - Automated pupil attendance data
- `prepare_pupil_attendance_data_termly.R` - Termly attendance data
- `prepare_SEN_data.R` - Special Educational Needs data

### Deprivation & social care
- `prepare_idaci_data.R` - Income Deprivation Affecting Children Index
- `prepare_lookedafter_data.R` - Looked after children data
- `prepare_pupil_premium_data.R` - Pupil premium funding data

### Health & demographics
- `prepare_health_index_scores.R` - Health index scores
- `prepare_population_estimate_data.R` - Population estimates

### Geography & administrative data
- `prepare_la_codes.R` - Local authority codes and lookups
- `prepare_la_geometry_data.R` - Local authority geographical boundaries
- `prepare_msoa_geometry_data.R` - MSOA geographical boundaries
- `upload_la_name_lookup.R` - Upload LA name lookup tables

### Ofsted inspection data
- `prepare_area_send.R` - Area SEND OS/MI data

## Python Scripts

### Web Scraping
Located in `python/dcs_web_scraping/`:
- `dcs_web_scrape.py` - Web scraping for Director of Children's Services data
- `dcs_web_scrape_auto.py` - Automated version of DCS web scraping

### Helper Functions
- `python/helper_functions.py` - Shared Python utility functions

## Helper Functions

The `helpers/` directory contains reusable R functions:

- **helper_functions.R** - General utility functions for data manipulation
- **prep_data_functions.R** - Functions for data preparation workflows
- **prep_data_functions_sql.R** - Functions fot recreating SQL stored procedures
- **qa_functions.R** - Quality assurance and validation functions
- **constants.R** - Configuration constants and environment variables
- **env_variables.R** - Environment variable management

## Quality Assurance

### QA Report
The `qa_database_report.Rmd` file generates comprehensive quality assurance reports for uploaded data. To generate a QA report:

1. Open `qa_database_report.Rmd`
2. Ensure database connection is configured correctly
3. Click "Knit" or run `rmarkdown::render("qa_database_report.Rmd")`
4. The output HTML report will be generated in the same directory

### Testing
Tests are located in the `tests/` directory using the testthat framework. Run tests with:
```r
testthat::test_dir("tests")
```

## Usage

### Running R Data Preparation Scripts

1. Ensure you have the required input data files in the `data/` directory
2. Open an R terminal and set the working directory to this repository
3. Run the desired preparation script:
   ```r
   source("./R_data_prep_scripts/prepare_[dataset].R")
   ```

   Or run line by line in your R terminal.

### Running Python Scripts

1. Navigate to the `python/` directory
2. Activate the virtual environment
3. Run the desired script:
   ```bash
   python dcs_web_scraping/dcs_web_scrape_auto.py
   ```

## Data Sources

Data is sourced from various official statistics providers:

- **ONS** (Office for National Statistics) - Census data, population estimates, geographical boundaries
- **DfE** (Department for Education) - Education statistics, attendance, exclusions
- **Gov.uk** - Indices of Deprivation, IDACI scores
- **NOMIS** - Census and demographic data
- **ONS Open Geography Portal** - Geographical lookups and boundary data

## Database Integration

Scripts can upload prepared data directly to the Area Insights staging database using ODBC connections. Ensure you have:
- Appropriate database credentials configured
- ODBC driver installed and configured (See developer documentation)
- Database connection string set in environment variables

## Contributing

When adding new data preparation scripts:
1. Follow the naming convention: `prepare_[dataset_name].R`
2. Include data source documentation in comments
3. Use helper functions from the `helpers/` directory where possible
4. Add appropriate error checking and validation
5. Add unit tests
6. Update this README with a description of the new script

## Notes

- Geographic data uses Census 2021 boundaries unless otherwise specified
- Population data is for ages 0-18 unless otherwise specified
- All dates should be formatted consistently (YYYY-MM-DD)

## Detailed documentation

Exists in our developer documentation in the `AREA-INSIGHTS` repo.

