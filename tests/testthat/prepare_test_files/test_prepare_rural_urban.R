library(testthat)

mock_ruc_data <- readRDS(testthat::test_path("../test_data/prep_rural_urban_data.RDS"))

test_that("prep_ruc_download returns correct structure", {
    result <- prep_ruc_download(mock_ruc_data)
    
    # Check class
    expect_s3_class(result, "data.frame")
    
    # Check has rows and columns
    expect_true(nrow(result) > 0)
    expect_true(ncol(result) > 0)
    
    # Check required columns exist
    expected_cols <- c(
        "msoa_region_code", "ruc_name", "ruc_flag", 
        "ruc_settlement_class", "proportion_population_settlement_class",
        "ruc_relative_access", "proportion_population_relative_access"
    )
    expect_true(all(expected_cols %in% names(result)))
})

test_that("prep_ruc_download filters to England only", {
    result <- prep_ruc_download(mock_ruc_data)
    
    # Should only have England MSOAs (starting with E)
    expect_equal(nrow(result), 3)
    
    # All codes should start with E
    expect_true(all(startsWith(result$msoa_region_code, "E")))
})
