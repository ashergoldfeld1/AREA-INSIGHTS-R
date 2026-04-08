library(testthat)
library(dplyr)

test_that("prep_fes_providers_la_download selects correct columns", {
    # Create mock input data
    mock_input <- data.frame(
        delivery_la_code = c("E06000001", "E06000001", "E06000002"),
        provider_type = c("General Further Education College", "Specialist College", "General Further Education College"),
        other_column = c("value1", "value2", "value3"),
        stringsAsFactors = FALSE
    )
    
    result <- prep_fes_providers_la_download(mock_input)
    
    # Should have code and provider_type columns (renamed and transformed)
    expect_true("code" %in% colnames(result))
    expect_false("delivery_la_code" %in% colnames(result))
    expect_false("other_column" %in% colnames(result))
})

test_that("prep_fes_providers_la_download filters out 'z' codes", {
    # Create mock input data with 'z' code
    mock_input <- data.frame(
        delivery_la_code = c("E06000001", "E06000001", "z", "z"),
        provider_type = c("General Further Education College", "Specialist College", "General Further Education College", "Specialist College"),
        stringsAsFactors = FALSE
    )
    
    result <- prep_fes_providers_la_download(mock_input)
    
    # Should not contain any 'z' codes
    expect_false("z" %in% result$code)
    # Should only have E06000001
    expect_equal(unique(result$code), "E06000001")
})

test_that("prep_fes_providers_la_download converts provider_type to lowercase with underscores", {
    # Create mock input data with different provider types
    mock_input <- data.frame(
        delivery_la_code = c("E06000001", "E06000001", "E06000001"),
        provider_type = c("General Further Education College", "Specialist College", "sixth form college"),
        stringsAsFactors = FALSE
    )
    
    result <- prep_fes_providers_la_download(mock_input)
    
    # Check column names are converted correctly
    expected_cols <- c("code", "general_further_education_college", "specialist_college", "sixth_form_college")
    expect_true(all(expected_cols %in% colnames(result)))
    
    # Should be lowercase with underscores
    expect_false("General Further Education College" %in% colnames(result))
    expect_false("Specialist College" %in% colnames(result))
})

test_that("prep_fes_providers_la_download aggregates counts correctly", {
    # Create mock input data
    mock_input <- data.frame(
        delivery_la_code = c("E06000001", "E06000001", "E06000001", "E06000001", "E06000002"),
        provider_type = c("General Further Education College", "General Further Education College", 
                         "Specialist College", "Specialist College", "General Further Education College"),
        stringsAsFactors = FALSE
    )
    
    result <- prep_fes_providers_la_download(mock_input)
    
    # Should have 2 rows (one for each LA)
    expect_equal(nrow(result), 2)
    
    # Check counts for E06000001
    e06000001_row <- result[result$code == "E06000001", ]
    expect_equal(e06000001_row$general_further_education_college, 2)
    expect_equal(e06000001_row$specialist_college, 2)
    
    # Check counts for E06000002
    e06000002_row <- result[result$code == "E06000002", ]
    expect_equal(e06000002_row$general_further_education_college, 1)
})

test_that("prep_fes_providers_la_download fills missing provider types with 0", {
    # Create mock input data where not all LAs have all provider types
    mock_input <- data.frame(
        delivery_la_code = c("E06000001", "E06000001", "E06000002", "E06000002"),
        provider_type = c("General Further Education College", "General Further Education College", 
                         "Specialist College", "Specialist College"),
        stringsAsFactors = FALSE
    )
    
    result <- prep_fes_providers_la_download(mock_input)
    
    # E06000001 should have 0 for specialist_college
    e06000001_row <- result[result$code == "E06000001", ]
    expect_equal(e06000001_row$specialist_college, 0)
    
    # E06000002 should have 0 for general_further_education_college
    e06000002_row <- result[result$code == "E06000002", ]
    expect_equal(e06000002_row$general_further_education_college, 0)
})

test_that("prep_fes_providers_la_download handles mixed case provider types", {
    # Create mock input data with mixed case
    mock_input <- data.frame(
        delivery_la_code = c("E06000001", "E06000001", "E06000001"),
        provider_type = c("GENERAL FURTHER EDUCATION COLLEGE", "Specialist College", "Independent study provider"),
        stringsAsFactors = FALSE
    )
    
    result <- prep_fes_providers_la_download(mock_input)
    
    # All column names should be lowercase
    col_names <- colnames(result)
    expect_true(all(tolower(col_names) == col_names))
    
    # Spaces should be replaced with underscores
    expect_true(all(!grepl(" ", col_names[-1])))  # Exclude 'code' which may not have spaces
})

test_that("prep_fes_providers_la_download handles provider types with multiple spaces", {
    # Create mock input data
    mock_input <- data.frame(
        delivery_la_code = c("E06000001", "E06000001"),
        provider_type = c("General  Further  Education  College", "Specialist   College"),
        stringsAsFactors = FALSE
    )
    
    result <- prep_fes_providers_la_download(mock_input)
    
    # Should have replaced all spaces with underscores
    col_names <- colnames(result)
    # Check that spaces are replaced
    expect_false("General  Further  Education  College" %in% col_names)
})

test_that("prep_fes_providers_la_download returns tibble with code column first", {
    # Create mock input data
    mock_input <- data.frame(
        delivery_la_code = c("E06000001", "E06000002"),
        provider_type = c("General Further Education College", "Specialist College"),
        stringsAsFactors = FALSE
    )
    
    result <- prep_fes_providers_la_download(mock_input)
    
    # First column should be 'code'
    expect_equal(colnames(result)[1], "code")
    
    # Should be a data frame
    expect_true(is.data.frame(result))
})

test_that("prep_fes_providers_la_download handles empty input", {
    # Create empty mock input data
    mock_input <- data.frame(
        delivery_la_code = character(0),
        provider_type = character(0)
    )
    
    result <- prep_fes_providers_la_download(mock_input)
    
    # Should return empty data frame with 'code' column
    expect_equal(nrow(result), 0)
    expect_true("code" %in% colnames(result))
})

test_that("prep_fes_providers_la_download handles single row input", {
    # Create single row mock input data
    mock_input <- data.frame(
        delivery_la_code = "E06000001",
        provider_type = "General Further Education College",
        stringsAsFactors = FALSE
    )
    
    result <- prep_fes_providers_la_download(mock_input)
    
    # Should return single row
    expect_equal(nrow(result), 1)
    expect_equal(result$code, "E06000001")
    expect_equal(result$general_further_education_college, 1)
})
