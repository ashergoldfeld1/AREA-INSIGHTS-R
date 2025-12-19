library(testthat)
library(mockery)
library(DBI)
library(dplyr)

test_that("prep_ey_funded_takeup_download filters to most recent time period", {
    # Create mock data with multiple time periods
    mock_data <- data.frame(
        time_period = c(2023, 2023, 2024, 2024),
        age = c("2-year-olds", "3-year-olds", "2-year-olds", "3-year-olds"),
        geographic_level = c("Local authority", "Local authority", "Local authority", "Local authority"),
        region_name = c("", "", "", ""),
        new_la_code = c("E06000001", "E06000001", "E06000001", "E06000001"),
        region_code = c("", "", "", ""),
        country_code = c("", "", "", ""),
        number_children = c("100", "200", "120", "220"),
        number_eligible_children = c("500", "1000", "600", "1100"),
        percentage_eligible_children = c("20", "20", "20", "20")
    )
    
    # Mock get_population_data
    mock_population <- data.frame(
        area_code = c("E06000001"),
        age_1_population = c(5000),
        age_2_population = c(5100),
        age_3_population = c(5200),
        age_4_population = c(5300)
    )
    stub(prep_ey_funded_takeup_download, 'get_population_data', mock_population)
    
    result <- prep_ey_funded_takeup_download(mock_data)
    
    # Should only include 2024 data
    expect_true(all(result$takeup_number %in% c(120, 220)))
})

test_that("prep_ey_funded_takeup_download filters to 2, 3, and 4 year olds only", {
    # Create mock data with different age groups
    mock_data <- data.frame(
        time_period = c(2024, 2024, 2024, 2024),
        age = c("2-year-olds", "3-year-olds", "4-year-olds", "5-year-olds"),
        geographic_level = c("Local authority", "Local authority", "Local authority", "Local authority"),
        region_name = c("", "", "", ""),
        new_la_code = c("E06000001", "E06000001", "E06000001", "E06000001"),
        region_code = c("", "", "", ""),
        country_code = c("", "", "", ""),
        number_children = c("100", "200", "300", "400"),
        number_eligible_children = c("500", "1000", "1500", "2000"),
        percentage_eligible_children = c("20", "20", "20", "20")
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001"),
        age_1_population = c(5000),
        age_2_population = c(5100),
        age_3_population = c(5200),
        age_4_population = c(5300)
    )
    stub(prep_ey_funded_takeup_download, 'get_population_data', mock_population)
    
    result <- prep_ey_funded_takeup_download(mock_data)
    
    # Should only include 2, 3, 4 year olds
    expect_equal(nrow(result), 3)
    expect_true(all(result$age %in% c("2-year-olds", "3-year-olds", "4-year-olds")))
})

test_that("prep_ey_funded_takeup_download filters out Inner and Outer London regions", {
    # Create mock data with Inner and Outer London
    mock_data <- data.frame(
        time_period = c(2024, 2024, 2024, 2024),
        age = c("2-year-olds", "2-year-olds", "2-year-olds", "2-year-olds"),
        geographic_level = c("Regional", "Regional", "Regional", "Local authority"),
        region_name = c("Inner London", "Outer London", "North East", ""),
        new_la_code = c("", "", "", "E06000001"),
        region_code = c("E13000001", "E13000002", "E12000001", ""),
        country_code = c("", "", "", ""),
        number_children = c("1000", "1100", "500", "100"),
        number_eligible_children = c("5000", "5500", "2500", "500"),
        percentage_eligible_children = c("20", "20", "20", "20")
    )
    
    mock_population <- data.frame(
        area_code = c("E12000099", "E06000001"),
        age_1_population = c(50000, 5000),
        age_2_population = c(51000, 5100),
        age_3_population = c(52000, 5200),
        age_4_population = c(53000, 5300)
    )
    stub(prep_ey_funded_takeup_download, 'get_population_data', mock_population)
    
    result <- prep_ey_funded_takeup_download(mock_data)
    
    # Should exclude Inner and Outer London, and NE should be converted to combined region
    expect_false("E13000001" %in% result$code_urn)
    expect_false("E13000002" %in% result$code_urn)
    expect_true("E12000099" %in% result$code_urn)  # E12000001 converted to E12000099
    expect_false("E12000001" %in% result$code_urn)
})

test_that("prep_ey_funded_takeup_download handles LA, regional, and national codes correctly", {
    # Create mock data with different geographic levels
    mock_data <- data.frame(
        time_period = c(2024, 2024, 2024),
        age = c("2-year-olds", "2-year-olds", "2-year-olds"),
        geographic_level = c("Local authority", "Regional", "National"),
        region_name = c("", "North East", ""),
        new_la_code = c("E06000001", "", ""),
        region_code = c("", "E12000001", ""),
        country_code = c("", "", "E92000001"),
        number_children = c("100", "500", "5000"),
        number_eligible_children = c("500", "2500", "25000"),
        percentage_eligible_children = c("20", "20", "20")
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001", "E12000099", "E92000001"),
        age_1_population = c(5000, 50000, 500000),
        age_2_population = c(5100, 51000, 510000),
        age_3_population = c(5200, 52000, 520000),
        age_4_population = c(5300, 53000, 530000)
    )
    stub(prep_ey_funded_takeup_download, 'get_population_data', mock_population)
    
    result <- prep_ey_funded_takeup_download(mock_data)
    
    # Should use correct code based on geographic level (E12000001 converted to E12000099)
    expect_true("E06000001" %in% result$code_urn)
    expect_true("E12000099" %in% result$code_urn)  # E12000001 converted to E12000099
    expect_false("E12000001" %in% result$code_urn)
    expect_true("E92000001" %in% result$code_urn)
})

test_that("prep_ey_funded_takeup_download combines Yorkshire and North East regions", {
    # Create mock data with both regions
    mock_data <- data.frame(
        time_period = c(2024, 2024, 2024),
        age = c("2-year-olds", "2-year-olds", "2-year-olds"),
        geographic_level = c("Regional", "Regional", "Local authority"),
        region_name = c("Yorkshire and The Humber", "North East", ""),
        new_la_code = c("", "", "E06000001"),
        region_code = c("E12000003", "E12000001", ""),
        country_code = c("", "", ""),
        number_children = c("300", "200", "100"),
        number_eligible_children = c("1500", "1000", "500"),
        percentage_eligible_children = c("20", "20", "20")
    )
    
    mock_population <- data.frame(
        area_code = c("E12000099", "E06000001"),
        age_1_population = c(60000, 5000),
        age_2_population = c(61000, 5100),
        age_3_population = c(62000, 5200),
        age_4_population = c(63000, 5300)
    )
    stub(prep_ey_funded_takeup_download, 'get_population_data', mock_population)
    
    result <- prep_ey_funded_takeup_download(mock_data)
    
    # Should have E12000099 and not have original regions
    expect_true("E12000099" %in% result$code_urn)
    expect_false("E12000003" %in% result$code_urn)
    expect_false("E12000001" %in% result$code_urn)
    
    # Check combined values
    combined_row <- result[result$code_urn == "E12000099", ]
    expect_equal(combined_row$takeup_number, 500)
    expect_equal(combined_row$funded_number, 2500)
})

test_that("prep_ey_funded_takeup_download converts North Northamptonshire code", {
    # Create mock data with old North Northamptonshire code
    mock_data <- data.frame(
        time_period = c(2024),
        age = c("2-year-olds"),
        geographic_level = c("Local authority"),
        region_name = c(""),
        new_la_code = c("E10000023"),
        region_code = c(""),
        country_code = c(""),
        number_children = c("100"),
        number_eligible_children = c("500"),
        percentage_eligible_children = c("20")
    )
    
    mock_population <- data.frame(
        area_code = c("E06000065"),
        age_1_population = c(5000),
        age_2_population = c(5100),
        age_3_population = c(5200),
        age_4_population = c(5300)
    )
    stub(prep_ey_funded_takeup_download, 'get_population_data', mock_population)
    
    result <- prep_ey_funded_takeup_download(mock_data)
    
    # Should convert to E06000065
    expect_equal(result$code_urn, "E06000065")
})

test_that("prep_ey_funded_takeup_download converts West Northamptonshire code", {
    # Create mock data with old West Northamptonshire code
    mock_data <- data.frame(
        time_period = c(2024),
        age = c("2-year-olds"),
        geographic_level = c("Local authority"),
        region_name = c(""),
        new_la_code = c("E10000027"),
        region_code = c(""),
        country_code = c(""),
        number_children = c("100"),
        number_eligible_children = c("500"),
        percentage_eligible_children = c("20")
    )
    
    mock_population <- data.frame(
        area_code = c("E06000066"),
        age_1_population = c(5000),
        age_2_population = c(5100),
        age_3_population = c(5200),
        age_4_population = c(5300)
    )
    stub(prep_ey_funded_takeup_download, 'get_population_data', mock_population)
    
    result <- prep_ey_funded_takeup_download(mock_data)
    
    # Should convert to E06000066
    expect_equal(result$code_urn, "E06000066")
})

test_that("prep_ey_funded_takeup_download handles suppressed values (x and z)", {
    # Create mock data with x and z values
    mock_data <- data.frame(
        time_period = c(2024, 2024),
        age = c("2-year-olds", "3-year-olds"),
        geographic_level = c("Local authority", "Local authority"),
        region_name = c("", ""),
        new_la_code = c("E06000001", "E06000001"),
        region_code = c("", ""),
        country_code = c("", ""),
        number_children = c("x", "z"),
        number_eligible_children = c("500", "1000"),
        percentage_eligible_children = c("20", "20")
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001"),
        age_1_population = c(5000),
        age_2_population = c(5100),
        age_3_population = c(5200),
        age_4_population = c(5300)
    )
    stub(prep_ey_funded_takeup_download, 'get_population_data', mock_population)
    
    result <- prep_ey_funded_takeup_download(mock_data)
    
    # Should convert x and z to NA
    expect_true(is.na(result$takeup_number[result$age == "2-year-olds"]))
    expect_true(is.na(result$takeup_number[result$age == "3-year-olds"]))
})

test_that("prep_ey_funded_takeup_download groups by code_urn and age", {
    # Create mock data with multiple rows for same code and age
    mock_data <- data.frame(
        time_period = c(2024, 2024),
        age = c("2-year-olds", "2-year-olds"),
        geographic_level = c("Local authority", "Local authority"),
        region_name = c("", ""),
        new_la_code = c("E06000001", "E06000001"),
        region_code = c("", ""),
        country_code = c("", ""),
        number_children = c("100", "50"),
        number_eligible_children = c("500", "250"),
        percentage_eligible_children = c("20", "20")
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001"),
        age_1_population = c(5000),
        age_2_population = c(5100),
        age_3_population = c(5200),
        age_4_population = c(5300)
    )
    stub(prep_ey_funded_takeup_download, 'get_population_data', mock_population)
    
    result <- prep_ey_funded_takeup_download(mock_data)
    
    # Should sum the values
    expect_equal(nrow(result), 1)
    expect_equal(result$takeup_number, 150)
    expect_equal(result$funded_number, 750)
})

test_that("prep_ey_funded_takeup_download calculates takeup_percent correctly", {
    # Create mock data
    mock_data <- data.frame(
        time_period = c(2024),
        age = c("2-year-olds"),
        geographic_level = c("Local authority"),
        region_name = c(""),
        new_la_code = c("E06000001"),
        region_code = c(""),
        country_code = c(""),
        number_children = c("120"),
        number_eligible_children = c("600"),
        percentage_eligible_children = c("20")
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001"),
        age_1_population = c(5000),
        age_2_population = c(5100),
        age_3_population = c(5200),
        age_4_population = c(5300)
    )
    stub(prep_ey_funded_takeup_download, 'get_population_data', mock_population)
    
    result <- prep_ey_funded_takeup_download(mock_data)
    
    # Should calculate (120 / 600) * 100 = 20.00
    expect_equal(result$takeup_percent, 20.00)
})

test_that("prep_ey_funded_takeup_download handles zero eligible children for takeup_percent", {
    # Create mock data with zero eligible children
    mock_data <- data.frame(
        time_period = c(2024),
        age = c("2-year-olds"),
        geographic_level = c("Local authority"),
        region_name = c(""),
        new_la_code = c("E06000001"),
        region_code = c(""),
        country_code = c(""),
        number_children = c("0"),
        number_eligible_children = c("0"),
        percentage_eligible_children = c("0")
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001"),
        age_1_population = c(5000),
        age_2_population = c(5100),
        age_3_population = c(5200),
        age_4_population = c(5300)
    )
    stub(prep_ey_funded_takeup_download, 'get_population_data', mock_population)
    
    result <- prep_ey_funded_takeup_download(mock_data)
    
    # Should return 0 when both are 0
    expect_equal(result$takeup_percent, 0)
})

test_that("prep_ey_funded_takeup_download calculates funded_percent correctly for 2-year-olds", {
    # Create mock data
    mock_data <- data.frame(
        time_period = c(2024),
        age = c("2-year-olds"),
        geographic_level = c("Local authority"),
        region_name = c(""),
        new_la_code = c("E06000001"),
        region_code = c(""),
        country_code = c(""),
        number_children = c("120"),
        number_eligible_children = c("612"),
        percentage_eligible_children = c("20")
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001"),
        age_1_population = c(5000),
        age_2_population = c(5100),
        age_3_population = c(5200),
        age_4_population = c(5300)
    )
    stub(prep_ey_funded_takeup_download, 'get_population_data', mock_population)
    
    result <- prep_ey_funded_takeup_download(mock_data)
    
    # Should calculate (612 / 5100) * 100 = 12.00
    expect_equal(result$funded_percent, 12.00)
})

test_that("prep_ey_funded_takeup_download calculates funded_percent correctly for 3-year-olds", {
    # Create mock data
    mock_data <- data.frame(
        time_period = c(2024),
        age = c("3-year-olds"),
        geographic_level = c("Local authority"),
        region_name = c(""),
        new_la_code = c("E06000001"),
        region_code = c(""),
        country_code = c(""),
        number_children = c("120"),
        number_eligible_children = c("520"),
        percentage_eligible_children = c("20")
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001"),
        age_1_population = c(5000),
        age_2_population = c(5100),
        age_3_population = c(5200),
        age_4_population = c(5300)
    )
    stub(prep_ey_funded_takeup_download, 'get_population_data', mock_population)
    
    result <- prep_ey_funded_takeup_download(mock_data)
    
    # Should calculate (520 / 5200) * 100 = 10.00
    expect_equal(result$funded_percent, 10.00)
})

test_that("prep_ey_funded_takeup_download calculates funded_percent correctly for 4-year-olds", {
    # Create mock data
    mock_data <- data.frame(
        time_period = c(2024),
        age = c("4-year-olds"),
        geographic_level = c("Local authority"),
        region_name = c(""),
        new_la_code = c("E06000001"),
        region_code = c(""),
        country_code = c(""),
        number_children = c("120"),
        number_eligible_children = c("530"),
        percentage_eligible_children = c("20")
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001"),
        age_1_population = c(5000),
        age_2_population = c(5100),
        age_3_population = c(5200),
        age_4_population = c(5300)
    )
    stub(prep_ey_funded_takeup_download, 'get_population_data', mock_population)
    
    result <- prep_ey_funded_takeup_download(mock_data)
    
    # Should calculate (530 / 5300) * 100 = 10.00
    expect_equal(result$funded_percent, 10.00)
})

test_that("prep_ey_funded_takeup_download rounds percentages to 2 decimal places", {
    # Create mock data with values that need rounding
    mock_data <- data.frame(
        time_period = c(2024),
        age = c("2-year-olds"),
        geographic_level = c("Local authority"),
        region_name = c(""),
        new_la_code = c("E06000001"),
        region_code = c(""),
        country_code = c(""),
        number_children = c("123"),
        number_eligible_children = c("456"),
        percentage_eligible_children = c("20")
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001"),
        age_1_population = c(5000),
        age_2_population = c(5100),
        age_3_population = c(5200),
        age_4_population = c(5300)
    )
    stub(prep_ey_funded_takeup_download, 'get_population_data', mock_population)
    
    result <- prep_ey_funded_takeup_download(mock_data)
    
    # Should round to 2 decimal places
    expect_equal(result$takeup_percent, 26.97)
    expect_equal(result$funded_percent, 8.94)
})

test_that("prep_ey_funded_takeup_download returns correct columns", {
    # Create minimal mock data
    mock_data <- data.frame(
        time_period = c(2024),
        age = c("2-year-olds"),
        geographic_level = c("Local authority"),
        region_name = c(""),
        new_la_code = c("E06000001"),
        region_code = c(""),
        country_code = c(""),
        number_children = c("100"),
        number_eligible_children = c("500"),
        percentage_eligible_children = c("20")
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001"),
        age_1_population = c(5000),
        age_2_population = c(5100),
        age_3_population = c(5200),
        age_4_population = c(5300)
    )
    stub(prep_ey_funded_takeup_download, 'get_population_data', mock_population)
    
    result <- prep_ey_funded_takeup_download(mock_data)
    
    # Check column names
    expected_cols <- c("code_urn", "age", "takeup_number", "funded_number", "takeup_percent", "funded_percent")
    expect_equal(names(result), expected_cols)
})

test_that("prep_ey_funded_takeup_download joins with population data correctly", {
    # Create mock data
    mock_data <- data.frame(
        time_period = c(2024),
        age = c("2-year-olds"),
        geographic_level = c("Local authority"),
        region_name = c(""),
        new_la_code = c("E06000001"),
        region_code = c(""),
        country_code = c(""),
        number_children = c("100"),
        number_eligible_children = c("500"),
        percentage_eligible_children = c("20")
    )
    
    mock_population <- data.frame(
        area_code = c("E06000001"),
        age_1_population = c(5000),
        age_2_population = c(5100),
        age_3_population = c(5200),
        age_4_population = c(5300)
    )
    stub(prep_ey_funded_takeup_download, 'get_population_data', mock_population)
    
    result <- prep_ey_funded_takeup_download(mock_data)
    
    # Should successfully join
    expect_equal(nrow(result), 1)
    expect_false(is.na(result$funded_percent))
})
