library(testthat)
library(mockery)
library(DBI)
library(dplyr)

test_that("get_population_data returns a data frame", {
    result <- get_population_data()
    expect_s3_class(result, "data.frame")
})

test_that("get_population_data has expected columns", {
    result <- get_population_data()
    
    # Check for essential columns from the _area_populations table
    expected_columns <- c(
        "area_level", "area_code", "total_population",
        "age_0_population", "age_1_population", "age_2_population", "age_3_population", "age_4_population",
        "age_5_population", "age_6_population", "age_7_population", "age_8_population", "age_9_population",
        "age_10_population", "age_11_population", "age_12_population", "age_13_population", "age_14_population",
        "age_15_population", "age_16_population", "age_17_population", "age_18_population", "age_19_population",
        "age_20_population", "age_21_population", "age_22_population", "age_23_population", "age_24_population",
        "ey_population", "primary_population", "secondary_population", "young_population", "over_25_population",
        "age_16_17_population", "age_16_18_population", "age_19_21_population", "age_22_24_population",
        "age_0_population_percent", "age_1_population_percent", "age_2_population_percent", "age_3_population_percent",
        "age_4_population_percent", "age_5_population_percent", "age_6_population_percent", "age_7_population_percent",
        "age_8_population_percent", "age_9_population_percent", "age_10_population_percent", "age_11_population_percent",
        "age_12_population_percent", "age_13_population_percent", "age_14_population_percent", "age_15_population_percent",
        "age_16_population_percent", "age_17_population_percent", "age_18_population_percent", "age_19_population_percent",
        "age_20_population_percent", "age_21_population_percent", "age_22_population_percent", "age_23_population_percent",
        "age_24_population_percent", "age_16_17_population_percent", "age_16_18_population_percent",
        "age_19_21_population_percent", "age_22_24_population_percent", "ey_population_percent",
        "primary_population_percent", "secondary_population_percent", "young_population_percent", "over_25_population_percent"
    )
    
    for (col in expected_columns) {
        expect_true(col %in% colnames(result), 
                   info = paste("Column", col, "should be present"))
    }
})

test_that("get_population_data returns non-empty data", {
    result <- get_population_data()
    expect_true(nrow(result) > 0, 
               info = "Should return at least some population data")
})

test_that("get_population_data area_code column contains valid codes", {
    result <- get_population_data()
    
    # Check that area_codes are character strings
    expect_type(result$area_code, "character")
    
    # Check that area_codes start with E
    valid_prefixes <- c("E")
    all_valid <- all(substr(result$area_code, 1, 1) %in% valid_prefixes)
    expect_true(all_valid, 
               info = "All area codes should start with E")
})

test_that("get_population_data population columns are numeric", {
    result <- get_population_data()
    
    # Get all population columns (excluding percent columns)
    population_cols <- grep("_population$|^total_population$", names(result), value = TRUE)
    population_cols <- setdiff(population_cols, grep("_percent$", names(result), value = TRUE))
    
    for (col in population_cols) {
        expect_true(is.numeric(result[[col]]), 
                   info = paste("Column", col, "should be numeric"))
    }
})

test_that("get_population_data population values are non-negative", {
    result <- get_population_data()
    
    # Get all population columns (excluding percent columns)
    population_cols <- grep("_population$|^total_population$", names(result), value = TRUE)
    population_cols <- setdiff(population_cols, grep("_percent$", names(result), value = TRUE))
    
    for (col in population_cols) {
        # Check for non-negative values (excluding NAs)
        non_na_pops <- result[[col]][!is.na(result[[col]])]
        if (length(non_na_pops) > 0) {
            expect_true(all(non_na_pops >= 0), 
                       info = paste("All values in", col, "should be non-negative"))
        }
    }
})

test_that("get_population_data includes national, regional, and LA codes", {
    result <- get_population_data()
    
    # National code (England)
    expect_true(any(result$area_code == "E92000001"), 
               info = "Should include England (E92000001)")
    
    # At least one regional code (E12XXXXXX)
    regional_codes <- grepl("^E12", result$area_code)
    expect_true(any(regional_codes), 
               info = "Should include at least one regional code")
    
    # At least one LA code (E06XXXXXX, E07XXXXXX, E08XXXXXX, E09XXXXXX, E10XXXXXX)
    la_codes <- grepl("^E0[6-9]|^E10", result$area_code)
    expect_true(any(la_codes), 
               info = "Should include at least one LA code")

    # At least one MSOA code (E02XXXXXX)
    msoa_codes <- grepl("^E02", result$area_code)
    expect_true(any(msoa_codes), 
               info = "Should include at least one MSOA code")
})

test_that("get_population_data percent columns are numeric and valid", {
    result <- get_population_data()
    
    # Get all percent columns
    percent_cols <- grep("_percent$", names(result), value = TRUE)
    
    for (col in percent_cols) {
        # Check numeric type
        expect_true(is.numeric(result[[col]]), 
                   info = paste("Column", col, "should be numeric"))
        
        # Check values are between 0 and 100 (or NA)
        non_na_vals <- result[[col]][!is.na(result[[col]])]
        if (length(non_na_vals) > 0) {
            expect_true(all(non_na_vals >= 0 & non_na_vals <= 100), 
                       info = paste("All values in", col, "should be between 0 and 100"))
        }
    }
})

# Mocked unit tests
test_that("get_population_data calls tbl with correct parameters (mocked)", {
    # Create mock data
    mock_data <- data.frame(
        area_level = c("National", "Regional", "LA"),
        area_code = c("E92000001", "E12000001", "E06000001"),
        total_population = c(50000000, 2500000, 150000),
        age_0_population = c(500000, 25000, 1500),
        ey_population = c(2500000, 125000, 7500),
        stringsAsFactors = FALSE
    )
    
    # Create mock tbl result that has a collect method
    mock_tbl_result <- structure(
        list(data = mock_data),
        class = c("mock_tbl", "data.frame")
    )
    
    # Mock the collect function to return our mock data
    collect_mock <- function(x) {
        return(mock_data)
    }
    
    # Stub both tbl and collect
    stub(get_population_data, 'tbl', mock_tbl_result)
    stub(get_population_data, 'collect', collect_mock)
    
    result <- get_population_data()
    
    expect_equal(nrow(result), 3)
    expect_equal(result$area_code, c("E92000001", "E12000001", "E06000001"))
    expect_equal(result$total_population, c(50000000, 2500000, 150000))
})

test_that("get_population_data handles empty result gracefully (mocked)", {
    # Create empty mock data
    mock_data <- data.frame(
        area_level = character(0),
        area_code = character(0),
        total_population = numeric(0),
        stringsAsFactors = FALSE
    )
    
    # Create mock tbl result
    mock_tbl_result <- structure(
        list(data = mock_data),
        class = c("mock_tbl", "data.frame")
    )
    
    # Mock the collect function
    collect_mock <- function(x) {
        return(mock_data)
    }
    
    # Stub both tbl and collect
    stub(get_population_data, 'tbl', mock_tbl_result)
    stub(get_population_data, 'collect', collect_mock)
    
    result <- get_population_data()
    
    expect_equal(nrow(result), 0)
    expect_s3_class(result, "data.frame")
})

test_that("get_population_data returns correct data types (mocked)", {
    # Create mock data with specific types
    mock_data <- data.frame(
        area_level = c("National", "Regional"),
        area_code = c("E92000001", "E12000003"),
        total_population = c(56000000L, 5500000L),
        age_0_population = c(560000L, 55000L),
        age_0_population_percent = c(1.0, 1.0),
        stringsAsFactors = FALSE
    )
    
    # Create mock tbl result
    mock_tbl_result <- structure(
        list(data = mock_data),
        class = c("mock_tbl", "data.frame")
    )
    
    # Mock the collect function
    collect_mock <- function(x) {
        return(mock_data)
    }
    
    # Stub both tbl and collect
    stub(get_population_data, 'tbl', mock_tbl_result)
    stub(get_population_data, 'collect', collect_mock)
    
    result <- get_population_data()
    
    expect_type(result$area_level, "character")
    expect_type(result$area_code, "character")
    expect_true(is.numeric(result$total_population))
    expect_true(is.numeric(result$age_0_population))
    expect_true(is.numeric(result$age_0_population_percent))
})
