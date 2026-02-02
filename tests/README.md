# AREA-INSIGHTS-R Test Suite

This directory contains the comprehensive test suite for the AREA-INSIGHTS-R project using the `testthat` framework.

## Test Structure

The test suite is organised into three main categories:

```
tests/testthat/
├── function_test_files/        # QA and utility function tests
├── helper_functions_test_files/ # Helper and web scraping function tests
└── prepare_test_files/         # Data preparation pipeline tests
```

## Running Tests

### Run All Tests
```R
# From project root
source("./tests/testthat.R")
```

### Run Specific Test Category
```R
library(testthat)

# Run only function tests
test_dir("./tests/testthat/function_test_files")

# Run only helper function tests
test_dir("./tests/testthat/helper_functions_test_files")

# Run only prepare/data pipeline tests
test_dir("./tests/testthat/prepare_test_files")
```

### Run Individual Test File
```R
library(testthat)
source("./helpers/helper_functions.R")  # Source required dependencies

# Example: Run specific test
test_file("./tests/testthat/function_test_files/test_announcements_functions.R")
```

## Test Categories

### 1. Function Tests (`function_test_files/`)

Tests for quality assurance and validation functions:

- **`test_announcements_functions.R`** - Announcements system functions
  - `generate_content()` - HTML content generation
  - `add_announcement()` - Database announcement insertion
  - `update_changelog()` - Changelog file updates
  - Security and validation tests

- **`test_check_missing_area_codes.R`** - Area code validation
  - Missing area code detection
  - Extra area code identification
  - Different area levels (LA, region, national)

- **`test_display_missing_area_codes.R`** - Missing area code display
  - Console output formatting
  - Warning and error messages

- **`test_check_data_tables_match.R`** - Data table comparison
  - Schema validation
  - Data consistency checks

### 2. Helper Function Tests (`helper_functions_test_files/`)

Tests for utility and web scraping functions:

#### Web Scraping Functions
- **`test_web_scrape_new_page.R`** - New page detection on websites
- **`test_web_scrape_publication_date.R`** - Publication date extraction
- **`test_web_scrape_check_successful_download.R`** - Download verification
- **`test_web_scrap_download_url.R`** - URL download functionality

#### Data Retrieval Functions
- **`test_get_population_data.R`** - Population data retrieval from database
  - Column validation
  - Data type checks
  - Population calculations

- **`test_get_la_codes.R`** - Local authority code retrieval
  - ONS code validation
  - LA name matching

#### Data Transformation Functions
- **`test_combine_yorkshire_NE_region.R`** - Regional data combination
  - Yorkshire and North East region merging
  - Regional aggregation logic

### 3. Data Preparation Tests (`prepare_test_files/`)

Tests for data preparation and ETL pipeline functions:

#### Geography & Codes
- **`test_get_la_name_ons_codes.R`** - LA name and ONS code mapping
- **`test_la_geography_download.R`** - Geographic boundary data download
- **`test_prepare_la_codes.R`** - LA code preparation for database
- **`test_prepare_msoa_geometry.R`** - MSOA geographic data preparation

#### Population & Demographics
- **`test_prep_area_populations_download.R`** - Area population data download
- **`test_prepare_idaci_data.R`** - Income Deprivation Affecting Children Index

#### Early Years (EY)
- **`test_prepare_ey_funded_takeup.R`** - Early years funded place uptake
- **`test_prepare_ey_obesity.R`** - Early years obesity data
- **`test_prepare_ey_oral.R`** - Early years oral health data
- **`test_prepare_ey_pp_area.R`** - Early years pupil premium by area

#### Key Stage Performance
- **`test_key_stage_2_revised.R`** - Key Stage 2 assessment data
- **`test_key_stage_4.R`** - Key Stage 4 (GCSE) performance data
- **`test_phonics_data.R`** - Phonics screening check data
- **`test_multiplication_tables.R`** - Multiplication tables check data

#### Attendance & Exclusions
- **`test_prepare_attendance_weekly.R`** - Weekly attendance data
- **`test_prepare_exclusions_suspensions_data.R`** - Exclusions and suspensions

#### Special Educational Needs (SEN/SEND)
- **`test_prepare_area_send.R`** - Area-level SEND data
- **`test_prep_sen_area_download.R`** - SEN area data download
- **`test_prep_sen_ey_age_area_download.R`** - SEN early years by age and area
- **`test_prepare_ehcp_data.R`** - Education, Health and Care Plans

#### Free School Meals (FSM) & Pupil Premium
- **`test_prepare_area_fsm.R`** - Area-level FSM data
- **`test_prepare_school_fsm.R`** - School-level FSM data
- **`test_prepare_pupil_premium.R`** - Pupil premium data
- **`test_prepare_fsm_sen_attendance.R`** - Combined FSM, SEN, and attendance

#### Other Student Data
- **`test_prepare_eal_data.R`** - English as an Additional Language
- **`test_prepare_lookedafter_data.R`** - Looked after children data
- **`test_prepare_lookedafter_agegroup.R`** - Looked after children by age group
- **`test_prepare_cross_border_movement.R`** - Cross-border pupil movement
- **`test_prep_ehe_data_download.R`** - Electively home educated children

#### Post-16 Education
- **`test_prepare_fes_neet_data.R`** - NEET (Not in Education, Employment, or Training)
- **`test_prepare_fes_destinations.R`** - Further education destinations

#### Health & Wellbeing
- **`test_prepare_health_index_scores.R`** - Health index scores by area

## Test Dependencies

Tests require the following packages:
- `testthat` - Testing framework
- `mockery` - Function mocking (for some tests)
- `DBI` - Database interface
- `dplyr` - Data manipulation
- `dbplyr` - Database backend for dplyr
- `glue` - String interpolation
- `htmltools` - HTML generation and escaping


## Database Connection

Many tests require connection to the Area Insights staging database. Ensure:
1. Database connection is configured in `./helpers/constants.R`
2. `daisy_area_insights_staging` connection object is available
3. Required tables exist in the database

## Writing New Tests

When adding new functionality, follow these guidelines:

### 1. Test File Naming
- Use descriptive names starting with `test_`
- Place in appropriate category folder
- Match the function/script being tested

### 2. Test Organization
```R
library(testthat)
library(dplyr)
# ... other required libraries

# Source required files
source("./helpers/helper_functions.R")

# Group related tests
test_that("descriptive test name", {
    # Arrange: Set up test data
    input_data <- create_test_data()
    
    # Act: Execute function
    result <- function_to_test(input_data)
    
    # Assert: Verify expectations
    expect_equal(result, expected_output)
})
```

### 3. Test Coverage Goals
Include tests for:
- Happy path (normal operation)
- Edge cases (empty inputs, extreme values)
- Error handling (invalid inputs)
- Data validation (types, formats, ranges)
- Business logic (calculations, transformations)

### 4. Test Data
- Use minimal test data that covers key scenarios
- Create test fixtures when needed
- Clean up test data after tests
- Mock external dependencies when possible

## Test Maintenance

### Regular Maintenance Tasks
- Update tests when functions change
- Add tests for new features
- Remove tests for deprecated functions
- Update expected values if data sources change
- Check for deprecated testthat functions

### Test Quality Checks
- Tests should be independent (no order dependencies)
- Tests should be repeatable (same result every time)
- Tests should be fast (use mocking for slow operations)
- Tests should be clear (descriptive names and assertions)
