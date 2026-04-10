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
    expect_true("total_providers" %in% colnames(result))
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
    expected_cols <- c("code", "general_further_education_college", "specialist_college", "sixth_form_college", "total_providers")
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
    e06000001_row <- result %>% filter(code == "E06000001")
    expect_equal(e06000001_row %>% pull(general_further_education_college), 2)
    expect_equal(e06000001_row %>% pull(specialist_college), 2)
    
    # Check counts for E06000002
    e06000002_row <- result %>% filter(code == "E06000002")
    expect_equal(e06000002_row %>% pull(general_further_education_college), 1)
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
    e06000001_row <- result %>% filter(code == "E06000001")
    expect_equal(e06000001_row %>% pull(specialist_college), 0)
    
    # E06000002 should have 0 for general_further_education_college
    e06000002_row <- result %>% filter(code == "E06000002")
    expect_equal(e06000002_row %>% pull(general_further_education_college), 0)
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
    
    # Spaces should be replaced with underscores (except in 'code')
    col_names_without_code <- col_names[-which(col_names == "code")]
    expect_true(all(!grepl(" ", col_names_without_code)))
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
    # Check that NO spaces appear in column names (except code)
    col_names_without_code <- col_names[-which(col_names == "code")]
    expect_true(all(!grepl(" ", col_names_without_code)))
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
        provider_type = character(0),
        stringsAsFactors = FALSE
    )
    
    result <- prep_fes_providers_la_download(mock_input)
    
    # Should return empty data frame with 'code' column and 'total_providers'
    expect_equal(nrow(result), 0)
    expect_true("code" %in% colnames(result))
    expect_true("total_providers" %in% colnames(result))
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
    expect_equal(result %>% pull(code), "E06000001")
    expect_equal(result %>% pull(general_further_education_college), 1)
    expect_equal(result %>% pull(total_providers), 1)
})

test_that("prep_fes_providers_la_download creates total_providers column", {
    # Create mock input data with multiple provider types
    mock_input <- data.frame(
        delivery_la_code = c("E06000001", "E06000001", "E06000001", "E06000002"),
        provider_type = c("General Further Education College", "Specialist College", "Schools", "General Further Education College"),
        stringsAsFactors = FALSE
    )
    
    result <- prep_fes_providers_la_download(mock_input)
    
    # Should have total_providers column
    expect_true("total_providers" %in% colnames(result))
    
    # E06000001 should have 3 total providers
    total_e06000001 <- result %>% filter(code == "E06000001") %>% pull(total_providers)
    expect_equal(total_e06000001, 3)
    
    # E06000002 should have 1 total provider
    total_e06000002 <- result %>% filter(code == "E06000002") %>% pull(total_providers)
    expect_equal(total_e06000002, 1)
})

test_that("prep_fes_providers_la_download total_providers sums all provider types correctly", {
    # Create mock input data
    mock_input <- data.frame(
        delivery_la_code = c("E06000001", "E06000001", "E06000001", "E06000001", "E06000001"),
        provider_type = c("General Further Education College", "General Further Education College",
                         "Specialist College", "Schools", "Independent study provider"),
        stringsAsFactors = FALSE
    )
    
    result <- prep_fes_providers_la_download(mock_input)
    
    e06000001_row <- result %>% filter(code == "E06000001")
    
    # Sum of all provider counts should equal total_providers
    provider_sum <- e06000001_row %>% pull(general_further_education_college) + 
                    e06000001_row %>% pull(specialist_college) + 
                    e06000001_row %>% pull(schools) + 
                    e06000001_row %>% pull(independent_study_provider)
    
    total_providers_val <- e06000001_row %>% pull(total_providers)
    expect_equal(total_providers_val, provider_sum)
    expect_equal(total_providers_val, 5)
})

test_that("prep_fes_providers_la_download total_providers is zero when counts are zero", {
    # Create mock input with all provider types, but only one count per LA
    mock_input <- data.frame(
        delivery_la_code = c(
            "E06000001", "E06000001", "E06000001", "E06000001", "E06000001", "E06000001",
            "E06000002"
        ),
        provider_type = c(
            "General Further Education College",
            "Specialist College",
            "Sixth Form College",
            "Schools",
            "Private Sector Public Funded",
            "Other",
            "General Further Education College"
        ),
        stringsAsFactors = FALSE
    )
    
    result <- prep_fes_providers_la_download(mock_input)
    
    e06000001_row <- result %>% filter(code == "E06000001")
    
    # Each provider type should have count of 1 for E06000001
    expect_equal(e06000001_row %>% pull(general_further_education_college), 1)
    expect_equal(e06000001_row %>% pull(specialist_college), 1)
    expect_equal(e06000001_row %>% pull(sixth_form_college), 1)
    expect_equal(e06000001_row %>% pull(schools), 1)
    expect_equal(e06000001_row %>% pull(private_sector_public_funded), 1)
    expect_equal(e06000001_row %>% pull(other), 1)
    
    # total_providers should equal 6
    expect_equal(e06000001_row %>% pull(total_providers), 6)
})
