library(testthat)
library(mockery)
library(DBI)
library(dplyr)

test_that("get_la_codes returns a data frame", {
    result <- get_la_codes()
    expect_s3_class(result, "data.frame")
})

test_that("get_la_codes has expected columns", {
    result <- get_la_codes()
    
    # Check for essential columns from the _area_populations table
    expected_columns <- c(
        "la_name", "dfe_code", "ons_code", "ofsted_region", "gor",
        "cygnum_id", "cygnum_name", "ons_name", "rsa_name", "authority_type",
        "previous_ons_code", "lais_code", "constabulary", "la_fostering_urn",
        "la_adoption_urn", "la_pfa_urn", "ofsted_url", "school_improvement_code"
    )
    
    for (col in expected_columns) {
        expect_true(col %in% colnames(result), 
                   info = paste("Column", col, "should be present"))
    }
})

test_that("get_la_codes returns non-empty data", {
    result <- get_la_codes()
    expect_true(nrow(result) > 0, 
               info = "Should return at least some local authority codes data")
})

test_that("get_la_codes area_code column contains valid codes", {
    result <- get_la_codes()
    
    # Check that ons_code are character strings
    expect_type(result$ons_code, "character")
    
    # Check that ons_code start with E
    valid_prefixes <- c("E")
    all_valid <- all(substr(result$ons_code, 1, 1) %in% valid_prefixes)
    expect_true(all_valid, 
               info = "All ons_code should start with E")
})