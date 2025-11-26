test_that("prep_fes_neet_download filters to most recent time period", {
    # Create mock data with multiple time periods
    mock_data <- data.frame(
        time_period = c(2023, 2023, 2024, 2024),
        Age = c("16-17", "16-17", "16-17", "16-17"),
        Characteristic_grouping = c("Total", "Total", "Total", "Total"),
        Characteristic = c("Total", "Total", "Total", "Total"),
        new_la_code = c("E06000001", "E06000002", "E06000001", "E06000002"),
        region_code = c("", "", "", ""),
        country_code = c("", "", "", ""),
        avgcohort = c(1000, 1100, 1200, 1300),
        avgNEETNK = c(100, 110, 120, 130),
        avgNEET = c(50, 55, 60, 65),
        avgNK = c(50, 55, 60, 65),
        NEETNKprop = c(10.0, 10.0, 10.0, 10.0),
        NEETprop = c(5.0, 5.0, 5.0, 5.0),
        Notknownprop = c(5.0, 5.0, 5.0, 5.0)
    )
    
    result <- prep_fes_neet_download(mock_data)
    
    # Should only include 2024 data (plus combined region row with 0 values)
    # Filter out the combined region row (E12000099)
    result_without_combined <- result[result$ons_code != "E12000099", ]
    expect_equal(nrow(result_without_combined), 2)
    expect_true(all(result_without_combined$number_of_16_to_17_year_olds_known_to_la %in% c(1200, 1300)))
})

test_that("prep_fes_neet_download filters to Age 16-17 only", {
    # Create mock data with multiple age groups
    mock_data <- data.frame(
        time_period = c(2024, 2024, 2024),
        Age = c("16-17", "18-24", "16-17"),
        Characteristic_grouping = c("Total", "Total", "Total"),
        Characteristic = c("Total", "Total", "Total"),
        new_la_code = c("E06000001", "E06000001", "E06000002"),
        region_code = c("", "", ""),
        country_code = c("", "", ""),
        avgcohort = c(1000, 2000, 1100),
        avgNEETNK = c(100, 200, 110),
        avgNEET = c(50, 100, 55),
        avgNK = c(50, 100, 55),
        NEETNKprop = c(10.0, 10.0, 10.0),
        NEETprop = c(5.0, 5.0, 5.0),
        Notknownprop = c(5.0, 5.0, 5.0)
    )
    
    result <- prep_fes_neet_download(mock_data)
    
    # Should only include 16-17 age group (plus combined region row)
    result_without_combined <- result[result$ons_code != "E12000099", ]
    expect_equal(nrow(result_without_combined), 2)
    expect_true(all(result_without_combined$number_of_16_to_17_year_olds_known_to_la %in% c(1000, 1100)))
})

test_that("prep_fes_neet_download filters to Total characteristic grouping and characteristic", {
    # Create mock data with various characteristics
    mock_data <- data.frame(
        time_period = c(2024, 2024, 2024, 2024),
        Age = c("16-17", "16-17", "16-17", "16-17"),
        Characteristic_grouping = c("Total", "Gender", "Total", "Total"),
        Characteristic = c("Total", "Total", "Male", "Total"),
        new_la_code = c("E06000001", "E06000001", "E06000001", "E06000002"),
        region_code = c("", "", "", ""),
        country_code = c("", "", "", ""),
        avgcohort = c(1000, 1000, 500, 1100),
        avgNEETNK = c(100, 100, 50, 110),
        avgNEET = c(50, 50, 25, 55),
        avgNK = c(50, 50, 25, 55),
        NEETNKprop = c(10.0, 10.0, 10.0, 10.0),
        NEETprop = c(5.0, 5.0, 5.0, 5.0),
        Notknownprop = c(5.0, 5.0, 5.0, 5.0)
    )
    
    result <- prep_fes_neet_download(mock_data)
    
    # Should only include Total/Total (plus combined region row)
    result_without_combined <- result[result$ons_code != "E12000099", ]
    expect_equal(nrow(result_without_combined), 2)
})

test_that("prep_fes_neet_download handles LA, regional, and national codes correctly", {
    # Create mock data with different geographic levels
    mock_data <- data.frame(
        time_period = c(2024, 2024, 2024),
        Age = c("16-17", "16-17", "16-17"),
        Characteristic_grouping = c("Total", "Total", "Total"),
        Characteristic = c("Total", "Total", "Total"),
        new_la_code = c("E06000001", "", ""),
        region_code = c("", "E12000004", ""),
        country_code = c("", "", "E92000001"),
        avgcohort = c(1000, 5000, 50000),
        avgNEETNK = c(100, 500, 5000),
        avgNEET = c(50, 250, 2500),
        avgNK = c(50, 250, 2500),
        NEETNKprop = c(10.0, 10.0, 10.0),
        NEETprop = c(5.0, 5.0, 5.0),
        Notknownprop = c(5.0, 5.0, 5.0)
    )
    
    result <- prep_fes_neet_download(mock_data)
    
    # Should use coalesce to pick the right code
    expect_true("E06000001" %in% result$ons_code)
    expect_true("E12000004" %in% result$ons_code)
    expect_true("E92000001" %in% result$ons_code)
})

test_that("prep_fes_neet_download combines Yorkshire and North East regions correctly", {
    # Create mock data with both regions
    mock_data <- data.frame(
        time_period = c(2024, 2024, 2024),
        Age = c("16-17", "16-17", "16-17"),
        Characteristic_grouping = c("Total", "Total", "Total"),
        Characteristic = c("Total", "Total", "Total"),
        new_la_code = c("", "", "E06000001"),
        region_code = c("E12000003", "E12000001", ""),
        country_code = c("", "", ""),
        avgcohort = c(3000, 2000, 1000),
        avgNEETNK = c(300, 200, 100),
        avgNEET = c(150, 100, 50),
        avgNK = c(150, 100, 50),
        NEETNKprop = c(10.0, 10.0, 10.0),
        NEETprop = c(5.0, 5.0, 5.0),
        Notknownprop = c(5.0, 5.0, 5.0)
    )
    
    result <- prep_fes_neet_download(mock_data)
    
    # Should have E12000099 and not have original regions
    expect_true("E12000099" %in% result$ons_code)
    expect_false("E12000003" %in% result$ons_code)
    expect_false("E12000001" %in% result$ons_code)
    
    # Check combined values
    combined_row <- result[result$ons_code == "E12000099", ]
    expect_equal(combined_row$number_of_16_to_17_year_olds_known_to_la, 5000)
    expect_equal(combined_row$total_number_neet_or_not_known, 500)
    expect_equal(combined_row$total_number_known_to_be_neet, 250)
    expect_equal(combined_row$total_number_activity_not_known, 250)
})

test_that("prep_fes_neet_download calculates combined region percentages correctly", {
    # Create mock data with specific values for percentage calculation
    mock_data <- data.frame(
        time_period = c(2024, 2024),
        Age = c("16-17", "16-17"),
        Characteristic_grouping = c("Total", "Total"),
        Characteristic = c("Total", "Total"),
        new_la_code = c("", ""),
        region_code = c("E12000003", "E12000001"),
        country_code = c("", ""),
        avgcohort = c(4000, 1000),
        avgNEETNK = c(400, 100),
        avgNEET = c(200, 50),
        avgNK = c(200, 50),
        NEETNKprop = c(10.0, 10.0),
        NEETprop = c(5.0, 5.0),
        Notknownprop = c(5.0, 5.0)
    )
    
    result <- prep_fes_neet_download(mock_data)
    
    # Should check calculated percentages
    combined_row <- result[result$ons_code == "E12000099", ]
    expect_equal(combined_row$percent_neet_or_not_known, 10.0)
    expect_equal(combined_row$percent_known_to_be_neet, 5.0)
    expect_equal(combined_row$percent_activity_not_known, 5.0)
})

test_that("prep_fes_neet_download converts numeric columns correctly", {
    # Create mock data with character values
    mock_data <- data.frame(
        time_period = c(2024, 2024),
        Age = c("16-17", "16-17"),
        Characteristic_grouping = c("Total", "Total"),
        Characteristic = c("Total", "Total"),
        new_la_code = c("E06000001", "E06000002"),
        region_code = c("", ""),
        country_code = c("", ""),
        avgcohort = c("1000", "1100"),
        avgNEETNK = c("100", "110"),
        avgNEET = c("50", "55"),
        avgNK = c("50", "55"),
        NEETNKprop = c("10.0", "10.0"),
        NEETprop = c("5.0", "5.0"),
        Notknownprop = c("5.0", "5.0"),
        stringsAsFactors = FALSE
    )
    
    result <- prep_fes_neet_download(mock_data)
    
    # Should have all numeric columns as numeric type
    expect_true(is.numeric(result$number_of_16_to_17_year_olds_known_to_la))
    expect_true(is.numeric(result$total_number_neet_or_not_known))
    expect_true(is.numeric(result$total_number_known_to_be_neet))
    expect_true(is.numeric(result$total_number_activity_not_known))
    expect_true(is.numeric(result$percent_neet_or_not_known))
    expect_true(is.numeric(result$percent_known_to_be_neet))
    expect_true(is.numeric(result$percent_activity_not_known))
})

test_that("prep_fes_neet_download rounds numeric values to 3 decimal places", {
    # Create mock data with values that need rounding
    mock_data <- data.frame(
        time_period = c(2024),
        Age = c("16-17"),
        Characteristic_grouping = c("Total"),
        Characteristic = c("Total"),
        new_la_code = c("E06000001"),
        region_code = c(""),
        country_code = c(""),
        avgcohort = c(1003),
        avgNEETNK = c(103),
        avgNEET = c(51),
        avgNK = c(52),
        NEETNKprop = c(10.2675432),
        NEETprop = c(5.0834523),
        Notknownprop = c(5.1840909)
    )
    
    result <- prep_fes_neet_download(mock_data)
    
    # Should check rounding for the specific LA row
    la_row <- result[result$ons_code == "E06000001", ]
    expect_equal(la_row$percent_neet_or_not_known, 10.268)
    expect_equal(la_row$percent_known_to_be_neet, 5.083)
    expect_equal(la_row$percent_activity_not_known, 5.184)
})

test_that("prep_fes_neet_download returns correct column names", {
    mock_data <- data.frame(
        time_period = c(2024),
        Age = c("16-17"),
        Characteristic_grouping = c("Total"),
        Characteristic = c("Total"),
        new_la_code = c("E06000001"),
        region_code = c(""),
        country_code = c(""),
        avgcohort = c(1000),
        avgNEETNK = c(100),
        avgNEET = c(50),
        avgNK = c(50),
        NEETNKprop = c(10.0),
        NEETprop = c(5.0),
        Notknownprop = c(5.0)
    )
    
    result <- prep_fes_neet_download(mock_data)
    
    # Should check column names
    expected_cols <- c(
        "ons_code",
        "number_of_16_to_17_year_olds_known_to_la",
        "total_number_neet_or_not_known",
        "total_number_known_to_be_neet",
        "total_number_activity_not_known",
        "percent_neet_or_not_known",
        "percent_known_to_be_neet",
        "percent_activity_not_known"
    )
    expect_equal(names(result), expected_cols)
})

test_that("prep_fes_neet_download sorts results by ons_code", {
    # Create mock data in unsorted order
    mock_data <- data.frame(
        time_period = c(2024, 2024, 2024),
        Age = c("16-17", "16-17", "16-17"),
        Characteristic_grouping = c("Total", "Total", "Total"),
        Characteristic = c("Total", "Total", "Total"),
        new_la_code = c("E06000003", "E06000001", "E06000002"),
        region_code = c("", "", ""),
        country_code = c("", "", ""),
        avgcohort = c(1000, 1100, 1200),
        avgNEETNK = c(100, 110, 120),
        avgNEET = c(50, 55, 60),
        avgNK = c(50, 55, 60),
        NEETNKprop = c(10.0, 10.0, 10.0),
        NEETprop = c(5.0, 5.0, 5.0),
        Notknownprop = c(5.0, 5.0, 5.0)
    )
    
    result <- prep_fes_neet_download(mock_data)
    
    # Should be sorted (including combined region)
    result_without_combined <- result[result$ons_code != "E12000099", ]
    expect_equal(result_without_combined$ons_code, c("E06000001", "E06000002", "E06000003"))
    # Combined region should be present and sorted in correct position
    expect_true("E12000099" %in% result$ons_code)
})

test_that("prep_fes_neet_download handles NA values correctly", {
    # Create mock data with NA values
    mock_data <- data.frame(
        time_period = c(2024, 2024),
        Age = c("16-17", "16-17"),
        Characteristic_grouping = c("Total", "Total"),
        Characteristic = c("Total", "Total"),
        new_la_code = c("E06000001", ""),
        region_code = c("", "E12000004"),
        country_code = c("", ""),
        avgcohort = c(1000, NA),
        avgNEETNK = c(100, 500),
        avgNEET = c(50, 250),
        avgNK = c(50, 250),
        NEETNKprop = c(10.0, 10.0),
        NEETprop = c(5.0, 5.0),
        Notknownprop = c(5.0, 5.0)
    )
    
    result <- prep_fes_neet_download(mock_data)
    
    # Should handle NA values in sum calculations (plus combined region row)
    result_without_combined <- result[result$ons_code != "E12000099", ]
    expect_equal(nrow(result_without_combined), 2)
    expect_true(is.na(result$number_of_16_to_17_year_olds_known_to_la[result$ons_code == "E12000004"]))
})

test_that("prep_fes_neet_download handles empty string codes correctly", {
    # Create mock data with empty strings that should be converted to NA
    mock_data <- data.frame(
        time_period = c(2024, 2024),
        Age = c("16-17", "16-17"),
        Characteristic_grouping = c("Total", "Total"),
        Characteristic = c("Total", "Total"),
        new_la_code = c("E06000001", ""),
        region_code = c("", ""),
        country_code = c("", "E92000001"),
        avgcohort = c(1000, 50000),
        avgNEETNK = c(100, 5000),
        avgNEET = c(50, 2500),
        avgNK = c(50, 2500),
        NEETNKprop = c(10.0, 10.0),
        NEETprop = c(5.0, 5.0),
        Notknownprop = c(5.0, 5.0)
    )
    
    result <- prep_fes_neet_download(mock_data)
    
    # Should correctly use coalesce to get country_code
    expect_true("E92000001" %in% result$ons_code)
    result_without_combined <- result[result$ons_code != "E12000099", ]
    expect_equal(nrow(result_without_combined), 2)
})

test_that("prep_fes_neet_download only combines two specific regions", {
    # Create mock data with multiple regions
    mock_data <- data.frame(
        time_period = c(2024, 2024, 2024, 2024),
        Age = c("16-17", "16-17", "16-17", "16-17"),
        Characteristic_grouping = c("Total", "Total", "Total", "Total"),
        Characteristic = c("Total", "Total", "Total", "Total"),
        new_la_code = c("", "", "", ""),
        region_code = c("E12000003", "E12000001", "E12000004", "E12000005"),
        country_code = c("", "", "", ""),
        avgcohort = c(3000, 2000, 4000, 5000),
        avgNEETNK = c(300, 200, 400, 500),
        avgNEET = c(150, 100, 200, 250),
        avgNK = c(150, 100, 200, 250),
        NEETNKprop = c(10.0, 10.0, 10.0, 10.0),
        NEETprop = c(5.0, 5.0, 5.0, 5.0),
        Notknownprop = c(5.0, 5.0, 5.0, 5.0)
    )
    
    result <- prep_fes_neet_download(mock_data)
    
    # Should have E12000099 and other regions but not E12000003 or E12000001
    expect_true("E12000099" %in% result$ons_code)
    expect_true("E12000004" %in% result$ons_code)
    expect_true("E12000005" %in% result$ons_code)
    expect_false("E12000003" %in% result$ons_code)
    expect_false("E12000001" %in% result$ons_code)
    expect_equal(nrow(result), 3)  # E12000099, E12000004, E12000005
})
