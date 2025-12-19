library(testthat)
library(mockery)
library(DBI)
library(dplyr)

test_that("prep_ey_pp_area_download filters to most recent time period", {
    # Create mock data with multiple time periods
    mock_data <- data.frame(
        time_period = c(2023, 2023, 2024, 2024),
        age = c("Total", "Total", "Total", "Total"),
        year_group = c("Total", "Total", "Total", "Total"),
        basis_for_funding = c("Total", "Total", "Total", "Total"),
        disadvantage_type = c("Early years pupil premium", "Early years pupil premium", "Early years pupil premium", "Early years pupil premium"),
        geographic_level = c("Local authority", "Local authority", "Local authority", "Local authority"),
        region_name = c("", "", "", ""),
        new_la_code = c("E06000001", "E06000002", "E06000001", "E06000002"),
        region_code = c("", "", "", ""),
        country_code = c("", "", "", ""),
        number_children = c(100, 110, 120, 130)
    )
    
    # Mock get_population_data
    mock_population <- data.frame(
        area_code = c("E06000001", "E06000002"),
        ey_population = c(10000, 11000)
    )
    stub(prep_ey_pp_area_download, 'get_population_data', mock_population)
    
    result <- prep_ey_pp_area_download(mock_data)
    
    # Should only include 2024 data
    expect_equal(nrow(result), 2)
    expect_true(all(result$number_children %in% c(120, 130)))
})

test_that("prep_ey_pp_area_download filters to Total age, year_group, and basis_for_funding", {
    # Create mock data with various breakdowns
    mock_data <- data.frame(
        time_period = c(2024, 2024, 2024, 2024),
        age = c("Total", "3-year-olds", "Total", "Total"),
        year_group = c("Total", "Total", "Year 1", "Total"),
        basis_for_funding = c("Total", "Total", "Total", "Part-time"),
        disadvantage_type = c("Early years pupil premium", "Early years pupil premium", "Early years pupil premium", "Early years pupil premium"),
        geographic_level = c("Local authority", "Local authority", "Local authority", "Local authority"),
        region_name = c("", "", "", ""),
        new_la_code = c("E06000001", "E06000002", "E06000003", "E06000004"),
        region_code = c("", "", "", ""),
        country_code = c("", "", "", ""),
        number_children = c(100, 110, 120, 130)
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001"),
        ey_population = c(10000)
    )
    stub(prep_ey_pp_area_download, 'get_population_data', mock_population)
    
    result <- prep_ey_pp_area_download(mock_data)
    
    # Should only include Total/Total/Total
    expect_equal(nrow(result), 1)
    expect_equal(result$number_children, 100)
})

test_that("prep_ey_pp_area_download filters to Early years pupil premium disadvantage type", {
    # Create mock data with different disadvantage types
    mock_data <- data.frame(
        time_period = c(2024, 2024),
        age = c("Total", "Total"),
        year_group = c("Total", "Total"),
        basis_for_funding = c("Total", "Total"),
        disadvantage_type = c("Early years pupil premium", "Free school meals"),
        geographic_level = c("Local authority", "Local authority"),
        region_name = c("", ""),
        new_la_code = c("E06000001", "E06000002"),
        region_code = c("", ""),
        country_code = c("", ""),
        number_children = c(100, 110)
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001"),
        ey_population = c(10000)
    )
    stub(prep_ey_pp_area_download, 'get_population_data', mock_population)
    
    result <- prep_ey_pp_area_download(mock_data)
    
    # Should only include EYPP
    expect_equal(nrow(result), 1)
    expect_equal(result$number_children, 100)
})

test_that("prep_ey_pp_area_download filters out Inner and Outer London regions", {
    # Create mock data with Inner and Outer London
    mock_data <- data.frame(
        time_period = c(2024, 2024, 2024, 2024),
        age = c("Total", "Total", "Total", "Total"),
        year_group = c("Total", "Total", "Total", "Total"),
        basis_for_funding = c("Total", "Total", "Total", "Total"),
        disadvantage_type = c("Early years pupil premium", "Early years pupil premium", "Early years pupil premium", "Early years pupil premium"),
        geographic_level = c("Regional", "Regional", "Regional", "Local authority"),
        region_name = c("Inner London", "Outer London", "North East", ""),
        new_la_code = c("", "", "", "E06000001"),
        region_code = c("E13000001", "E13000002", "E12000001", ""),
        country_code = c("", "", "", ""),
        number_children = c(1000, 1100, 500, 100)
    )
    
    mock_population <- data.frame(
        area_code = c("E12000099", "E06000001"),
        ey_population = c(50000, 10000)
    )
    stub(prep_ey_pp_area_download, 'get_population_data', mock_population)
    
    result <- prep_ey_pp_area_download(mock_data)
    
    # Should exclude Inner and Outer London, and NE should be converted to combined region
    expect_false("E13000001" %in% result$code_urn)
    expect_false("E13000002" %in% result$code_urn)
    expect_true("E12000099" %in% result$code_urn)  # E12000001 converted to E12000099
    expect_false("E12000001" %in% result$code_urn)
})

test_that("prep_ey_pp_area_download handles LA, regional, and national codes correctly", {
    # Create mock data with different geographic levels
    mock_data <- data.frame(
        time_period = c(2024, 2024, 2024),
        age = c("Total", "Total", "Total"),
        year_group = c("Total", "Total", "Total"),
        basis_for_funding = c("Total", "Total", "Total"),
        disadvantage_type = c("Early years pupil premium", "Early years pupil premium", "Early years pupil premium"),
        geographic_level = c("Local authority", "Regional", "National"),
        region_name = c("", "North East", ""),
        new_la_code = c("E06000001", "", ""),
        region_code = c("", "E12000001", ""),
        country_code = c("", "", "E92000001"),
        number_children = c(100, 500, 5000)
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001", "E12000099", "E92000001"),
        ey_population = c(10000, 50000, 500000)
    )
    stub(prep_ey_pp_area_download, 'get_population_data', mock_population)
    
    result <- prep_ey_pp_area_download(mock_data)
    
    # Should use correct code based on geographic level (E12000001 converted to E12000099)
    expect_true("E06000001" %in% result$code_urn)
    expect_true("E12000099" %in% result$code_urn)  # E12000001 converted to E12000099
    expect_false("E12000001" %in% result$code_urn)
    expect_true("E92000001" %in% result$code_urn)
})

test_that("prep_ey_pp_area_download combines Yorkshire and North East regions", {
    # Create mock data with both regions
    mock_data <- data.frame(
        time_period = c(2024, 2024, 2024),
        age = c("Total", "Total", "Total"),
        year_group = c("Total", "Total", "Total"),
        basis_for_funding = c("Total", "Total", "Total"),
        disadvantage_type = c("Early years pupil premium", "Early years pupil premium", "Early years pupil premium"),
        geographic_level = c("Regional", "Regional", "Local authority"),
        region_name = c("Yorkshire and The Humber", "North East", ""),
        new_la_code = c("", "", "E06000001"),
        region_code = c("E12000003", "E12000001", ""),
        country_code = c("", "", ""),
        number_children = c(300, 200, 100)
    )
    
    mock_population <- data.frame(
        area_code = c("E12000099", "E06000001"),
        ey_population = c(60000, 10000)
    )
    stub(prep_ey_pp_area_download, 'get_population_data', mock_population)
    
    result <- prep_ey_pp_area_download(mock_data)
    
    # Should have E12000099 and not have original regions
    expect_true("E12000099" %in% result$code_urn)
    expect_false("E12000003" %in% result$code_urn)
    expect_false("E12000001" %in% result$code_urn)
    
    # Check combined values
    combined_row <- result[result$code_urn == "E12000099", ]
    expect_equal(combined_row$number_children, 500)
})

test_that("prep_ey_pp_area_download groups by code_urn and sums number_children", {
    # Arrange: Create mock data with duplicate codes
    mock_data <- data.frame(
        time_period = c(2024, 2024),
        age = c("Total", "Total"),
        year_group = c("Total", "Total"),
        basis_for_funding = c("Total", "Total"),
        disadvantage_type = c("Early years pupil premium", "Early years pupil premium"),
        geographic_level = c("Local authority", "Local authority"),
        region_name = c("", ""),
        new_la_code = c("E06000001", "E06000001"),
        region_code = c("", ""),
        country_code = c("", ""),
        number_children = c(100, 50)
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001"),
        ey_population = c(10000)
    )
    stub(prep_ey_pp_area_download, 'get_population_data', mock_population)
    
    result <- prep_ey_pp_area_download(mock_data)
    
    # Should sum the values
    expect_equal(nrow(result), 1)
    expect_equal(result$number_children, 150)
})

test_that("prep_ey_pp_area_download converts North Northamptonshire code", {
    # Create mock data with old North Northamptonshire code
    mock_data <- data.frame(
        time_period = c(2024),
        age = c("Total"),
        year_group = c("Total"),
        basis_for_funding = c("Total"),
        disadvantage_type = c("Early years pupil premium"),
        geographic_level = c("Local authority"),
        region_name = c(""),
        new_la_code = c("E10000023"),
        region_code = c(""),
        country_code = c(""),
        number_children = c(100)
    )
    
    mock_population <- data.frame(
        area_code = c("E06000065"),
        ey_population = c(10000)
    )
    stub(prep_ey_pp_area_download, 'get_population_data', mock_population)
    
    result <- prep_ey_pp_area_download(mock_data)
    
    # Should convert to E06000065
    expect_equal(result$code_urn, "E06000065")
})

test_that("prep_ey_pp_area_download converts West Northamptonshire code", {
    # Create mock data with old West Northamptonshire code
    mock_data <- data.frame(
        time_period = c(2024),
        age = c("Total"),
        year_group = c("Total"),
        basis_for_funding = c("Total"),
        disadvantage_type = c("Early years pupil premium"),
        geographic_level = c("Local authority"),
        region_name = c(""),
        new_la_code = c("E10000027"),
        region_code = c(""),
        country_code = c(""),
        number_children = c(100)
    )
    
    mock_population <- data.frame(
        area_code = c("E06000066"),
        ey_population = c(10000)
    )
    stub(prep_ey_pp_area_download, 'get_population_data', mock_population)
    
    result <- prep_ey_pp_area_download(mock_data)
    
    # Should convert to E06000066
    expect_equal(result$code_urn, "E06000066")
})

test_that("prep_ey_pp_area_download joins with population data correctly", {
    # Create mock data
    mock_data <- data.frame(
        time_period = c(2024),
        age = c("Total"),
        year_group = c("Total"),
        basis_for_funding = c("Total"),
        disadvantage_type = c("Early years pupil premium"),
        geographic_level = c("Local authority"),
        region_name = c(""),
        new_la_code = c("E06000001"),
        region_code = c(""),
        country_code = c(""),
        number_children = c(100)
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001"),
        ey_population = c(10000)
    )
    stub(prep_ey_pp_area_download, 'get_population_data', mock_population)
    
    result <- prep_ey_pp_area_download(mock_data)
    
    # Should successfully join
    expect_equal(nrow(result), 1)
    expect_false(is.na(result$percentage_pp))
})

test_that("prep_ey_pp_area_download calculates percentage correctly", {
    # Create mock data
    mock_data <- data.frame(
        time_period = c(2024),
        age = c("Total"),
        year_group = c("Total"),
        basis_for_funding = c("Total"),
        disadvantage_type = c("Early years pupil premium"),
        geographic_level = c("Local authority"),
        region_name = c(""),
        new_la_code = c("E06000001"),
        region_code = c(""),
        country_code = c(""),
        number_children = c(1234)
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001"),
        ey_population = c(10000)
    )
    stub(prep_ey_pp_area_download, 'get_population_data', mock_population)
    
    result <- prep_ey_pp_area_download(mock_data)
    
    # Should calculate percentage = (1234 / 10000) * 100 = 12.34
    expect_equal(result$percentage_pp, 12.34)
})

test_that("prep_ey_pp_area_download rounds percentage to 5 decimal places", {
    # Create mock data with values that need rounding
    mock_data <- data.frame(
        time_period = c(2024),
        age = c("Total"),
        year_group = c("Total"),
        basis_for_funding = c("Total"),
        disadvantage_type = c("Early years pupil premium"),
        geographic_level = c("Local authority"),
        region_name = c(""),
        new_la_code = c("E06000001"),
        region_code = c(""),
        country_code = c(""),
        number_children = c(1237)
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001"),
        ey_population = c(10000)
    )
    stub(prep_ey_pp_area_download, 'get_population_data', mock_population)
    
    result <- prep_ey_pp_area_download(mock_data)
    
    # Should round to 5 decimal places
    expect_equal(result$percentage_pp, 12.37)
})

test_that("prep_ey_pp_area_download returns correct columns", {
    # Create minimal mock data
    mock_data <- data.frame(
        time_period = c(2024),
        age = c("Total"),
        year_group = c("Total"),
        basis_for_funding = c("Total"),
        disadvantage_type = c("Early years pupil premium"),
        geographic_level = c("Local authority"),
        region_name = c(""),
        new_la_code = c("E06000001"),
        region_code = c(""),
        country_code = c(""),
        number_children = c(100)
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001"),
        ey_population = c(10000)
    )
    stub(prep_ey_pp_area_download, 'get_population_data', mock_population)
    
    result <- prep_ey_pp_area_download(mock_data)
    
    # Check column names
    expected_cols <- c("code_urn", "number_children", "percentage_pp")
    expect_equal(names(result), expected_cols)
})

test_that("prep_ey_pp_area_download converts number_children to numeric", {
    # Create mock data with character number_children
    mock_data <- data.frame(
        time_period = c(2024),
        age = c("Total"),
        year_group = c("Total"),
        basis_for_funding = c("Total"),
        disadvantage_type = c("Early years pupil premium"),
        geographic_level = c("Local authority"),
        region_name = c(""),
        new_la_code = c("E06000001"),
        region_code = c(""),
        country_code = c(""),
        number_children = c("100"),
        stringsAsFactors = FALSE
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001"),
        ey_population = c(10000)
    )
    stub(prep_ey_pp_area_download, 'get_population_data', mock_population)
    
    result <- prep_ey_pp_area_download(mock_data)
    
    # Should convert to numeric
    expect_true(is.numeric(result$number_children))
    expect_equal(result$number_children, 100)
})
