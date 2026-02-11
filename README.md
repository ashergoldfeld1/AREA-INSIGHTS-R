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
- [Announcements Management](#announcements-management)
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
├── announcements/           # Release announcements management
│   ├── announcements_functions.R  # Core functions for announcements
│   ├── update_announcements_table.R  # Script to upload new releases
│   └── CHANGELOG.md        # Automated changelog of all releases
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

## Announcements Management

The `announcements/` directory contains tools for managing platform release announcements that appear on Ofsted: explore an area.

### Overview

The announcements system allows you to:
- Track new features, improvements, and bug fixes for each release
- Automatically upload announcements to the staging database
- Maintain an automated changelog of all releases

### Files

- **update_announcements_table.R** - Main script for adding new release announcements
- **announcements_functions.R** - Core functions for generating and uploading announcements
- **CHANGELOG.md** - Automatically generated changelog of all releases

### How to Add a New Release Announcement

1. Open `announcements/update_announcements_table.R`

2. Update the release parameters at the top of the file:
   ```r
   release_date <- '30/01/2026'      # Format: 'dd/mm/yyyy'
   release_number <- '1.5.4'          # Format: 'X.Y.Z'
   ```

3. Add changes to the appropriate category vectors:
   ```r
   features <- c(
       "New feature 1",
       "New feature 2"
   )
   
   improvements <- c(
       "Improvement 1",
       "Improvement 2"
   )
   
   bug_fixes <- c(
       "Bug fix 1",
       "Bug fix 2"
   )
   ```
   Leave any empty categories as `c()` if there are no changes in that category.

4. Run the script:
   ```r
   source("./announcements/update_announcements_table.R")
   ```

5. The script will:
   - Validate your inputs (date format, release number format, etc.)
   - Check for duplicate release numbers
   - Generate HTML-formatted content
   - Upload the announcement to the `_announcements_table` in the Area Insights staging database
   - Update the `CHANGELOG.md` file with the new release

6. Commit the updated `CHANGELOG.md` and `update_announcements_table.R` files to the repository

### Validation Rules

The system validates:
- **Release date** must be in 'dd/mm/yyyy' format
- **Release number** must follow 'X.Y.Z' semantic versioning format
- **At least one change** must be provided (feature, improvement, or bug fix)
- **No duplicate releases** - each release number must be unique

### Output Format

Announcements are formatted in HTML with GOV.UK Design System styling:
- Each category (Features, Improvements, Bug fixes) appears as a separate section
- Items are displayed as bulleted lists
- Content is automatically HTML-escaped for security

### Example

```r
release_date <- '29/01/2026'
release_number <- '1.5.3'

features <- c()

improvements <- c(
    "Change 'Add to my list' button colour to show when a provider is saved",
    "Make the map page easier to navigate using only a keyboard",
    "Update the title of the further education and skills destinations table"
)

bug_fixes <- c(
    "Fix display of childcare register inspection data for inspections before September 2019",
    "Correct search bar text when accessing the site via direct URLs"
)

add_announcement(release_date, release_number, features, improvements, bug_fixes)
```

This will create an announcement titled "Release 1.5.3" with the specified improvements and bug fixes, upload it to the database, and update the changelog.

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

