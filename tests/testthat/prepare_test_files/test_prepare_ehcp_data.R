library(testthat)
library(dplyr)

# Mock the get_population_data function to avoid database dependency
get_population_data <- function() {
    data.frame(
        area_code = c("E06000001", "E06000002", "E12000004", "E92000001", "E06000053", "E06000065", "E06000066", "E06000060"),
        age_0_population = c(1000, 1100, 50000, 500000, 100, 2000, 1800, 1900),
        age_1_population = c(1000, 1100, 50000, 500000, 100, 2000, 1800, 1900),
        age_2_population = c(1000, 1100, 50000, 500000, 100, 2000, 1800, 1900),
        age_3_population = c(1000, 1100, 50000, 500000, 100, 2000, 1800, 1900),
        age_4_population = c(1000, 1100, 50000, 500000, 100, 2000, 1800, 1900),
        age_5_population = c(1000, 1100, 50000, 500000, 100, 2000, 1800, 1900)
    )
}

test_that("prep_ehcp_agegroup_area_download filters to most recent time period", {
    # Create mock data with multiple time periods
    mock_data <- data.frame(
        time_period = c(202324, 202324, 202425, 202425),
        breakdown_topic = rep("Child or young persons age", 4),
        breakdown = rep("under 3", 4),
        geographic_level = rep("Local authority", 4),
        new_la_code = c("E06000001", "E06000002", "E06000001", "E06000002"),
        region_code = c("", "", "", ""),
        country_code = c("", "", "", ""),
        ehcplans = c("10", "15", "20", "25")
    )
    
    result <- prep_ehcp_agegroup_area_download(mock_data)
    
    # Should only include most recent time period (202425)
    expect_true(all(result$code_urn %in% c("E06000001", "E06000002", "E06000053")))
    expect_equal(result[result$code_urn == "E06000001", "number_under_3", drop = TRUE], 20)
    expect_equal(result[result$code_urn == "E06000002", "number_under_3", drop = TRUE], 25)
})

test_that("prep_ehcp_agegroup_area_download filters to correct age groups", {
    # Create mock data with multiple age groups
    mock_data <- data.frame(
        time_period = c(202425, 202425, 202425, 202425, 202425),
        breakdown_topic = rep("Child or young persons age", 5),
        breakdown = c("under 3", "age 3", "age 4", "age 5", "age 6"),
        geographic_level = rep("Local authority", 5),
        new_la_code = rep("E06000001", 5),
        region_code = rep("", 5),
        country_code = rep("", 5),
        ehcplans = c("10", "15", "20", "25", "30")
    )
    
    result <- prep_ehcp_agegroup_area_download(mock_data)
    
    # Should only include under 3, age 3, age 4, age 5
    expect_true("number_under_3" %in% colnames(result))
    expect_true("number_age_3" %in% colnames(result))
    expect_true("number_age_4" %in% colnames(result))
    expect_true("number_age_5" %in% colnames(result))
    expect_false("number_age_6" %in% colnames(result))
})

test_that("prep_ehcp_agegroup_area_download handles LA, regional, and national codes correctly", {
    # Create mock data with different geographic levels
    mock_data <- data.frame(
        time_period = rep(202425, 3),
        breakdown_topic = rep("Child or young persons age", 3),
        breakdown = rep("under 3", 3),
        geographic_level = c("Local authority", "Regional", "National"),
        new_la_code = c("E06000001", "", ""),
        region_code = c("", "E12000004", ""),
        country_code = c("", "", "E92000001"),
        ehcplans = c("10", "500", "5000")
    )
    
    result <- prep_ehcp_agegroup_area_download(mock_data)
    
    # Should use correct code for each geographic level
    expect_true("E06000001" %in% result$code_urn)
    expect_true("E12000004" %in% result$code_urn)
    expect_true("E92000001" %in% result$code_urn)
})

test_that("prep_ehcp_agegroup_area_download combines Yorkshire and North East regions correctly", {
    # Create mock data with both regions
    mock_data <- data.frame(
        time_period = rep(202425, 6),
        breakdown_topic = rep("Child or young persons age", 6),
        breakdown = rep(c("under 3", "age 3"), 3),
        geographic_level = rep("Regional", 6),
        new_la_code = rep("", 6),
        region_code = c("E12000003", "E12000003", "E12000001", "E12000001", "E12000004", "E12000004"),
        country_code = rep("", 6),
        ehcplans = c("300", "400", "200", "300", "500", "600")
    )
    
    result <- prep_ehcp_agegroup_area_download(mock_data)
    
    # Should have E12000099 (combined) and not have original regions
    expect_true("E12000099" %in% result$code_urn)
    expect_false("E12000003" %in% result$code_urn)
    expect_false("E12000001" %in% result$code_urn)
    
    # Check combined values for Yorkshire & NE
    combined_row <- result[result$code_urn == "E12000099", ]
    expect_equal(combined_row$number_under_3, 500)  # 300 + 200
    expect_equal(combined_row$number_age_3, 700)    # 400 + 300
})

test_that("prep_ehcp_agegroup_area_download handles LA code conversions", {
    # Test North Yorkshire conversion
    mock_data <- data.frame(
        time_period = rep(202425, 4),
        breakdown_topic = rep("Child or young persons age", 4),
        breakdown = rep("under 3", 4),
        geographic_level = rep("Local authority", 4),
        new_la_code = c("E10000023", "E10000027", "E10000002", "E06000001"),
        region_code = rep("", 4),
        country_code = rep("", 4),
        ehcplans = c("10", "15", "20", "25")
    )
    
    result <- prep_ehcp_agegroup_area_download(mock_data)
    
    # Should convert old codes to new codes
    expect_true("E06000065" %in% result$code_urn)  # North Yorkshire
    expect_true("E06000066" %in% result$code_urn)  # Somerset
    expect_true("E06000060" %in% result$code_urn)  # Buckinghamshire
    expect_false("E10000023" %in% result$code_urn)
    expect_false("E10000027" %in% result$code_urn)
    expect_false("E10000002" %in% result$code_urn)
})

test_that("prep_ehcp_agegroup_area_download adds Isles of Scilly with NA values", {
    # Create minimal mock data
    mock_data <- data.frame(
        time_period = c(202425),
        breakdown_topic = c("Child or young persons age"),
        breakdown = c("under 3"),
        geographic_level = c("Local authority"),
        new_la_code = c("E06000001"),
        region_code = c(""),
        country_code = c(""),
        ehcplans = c("10")
    )
    
    result <- prep_ehcp_agegroup_area_download(mock_data)
    
    # Isles of Scilly should be present
    expect_true("E06000053" %in% result$code_urn)
    
    # Isles of Scilly values should be -999 (after NA conversion)
    isles_row <- result[result$code_urn == "E06000053", ]
    expect_equal(isles_row$number_under_3, -999)
    expect_equal(isles_row$number_age_3, -999)
    expect_equal(isles_row$number_age_4, -999)
    expect_equal(isles_row$number_age_5, -999)
})

test_that("prep_ehcp_agegroup_area_download handles suppressed data correctly", {
    # Create mock data with suppressed values (z, x, c, k)
    mock_data <- data.frame(
        time_period = rep(202425, 4),
        breakdown_topic = rep("Child or young persons age", 4),
        breakdown = rep("under 3", 4),
        geographic_level = rep("Local authority", 4),
        new_la_code = c("E06000001", "E06000002", "E06000065", "E06000066"),
        region_code = rep("", 4),
        country_code = rep("", 4),
        ehcplans = c("10", "z", "x", "c")
    )
    
    result <- prep_ehcp_agegroup_area_download(mock_data)
    
    # Suppressed values should become -999
    expect_equal(result[result$code_urn == "E06000001", "number_under_3", drop = TRUE], 10)
    expect_equal(result[result$code_urn == "E06000002", "number_under_3", drop = TRUE], -999)
    expect_equal(result[result$code_urn == "E06000065", "number_under_3", drop = TRUE], -999)
    expect_equal(result[result$code_urn == "E06000066", "number_under_3", drop = TRUE], -999)
})

test_that("prep_ehcp_agegroup_area_download groups and sums data by code_urn and breakdown", {
    # Create mock data with duplicate entries that need summing
    mock_data <- data.frame(
        time_period = rep(202425, 4),
        breakdown_topic = rep("Child or young persons age", 4),
        breakdown = c("under 3", "under 3", "age 3", "age 3"),
        geographic_level = rep("Local authority", 4),
        new_la_code = rep("E06000001", 4),
        region_code = rep("", 4),
        country_code = rep("", 4),
        ehcplans = c("10", "15", "20", "25")
    )
    
    result <- prep_ehcp_agegroup_area_download(mock_data)
    
    # Should sum duplicate entries
    expect_equal(result[result$code_urn == "E06000001", "number_under_3", drop = TRUE], 25)  # 10 + 15
    expect_equal(result[result$code_urn == "E06000001", "number_age_3", drop = TRUE], 45)     # 20 + 25
})

test_that("prep_ehcp_agegroup_area_download calculates percentages correctly", {
    # Create mock data
    mock_data <- data.frame(
        time_period = rep(202425, 4),
        breakdown_topic = rep("Child or young persons age", 4),
        breakdown = c("under 3", "age 3", "age 4", "age 5"),
        geographic_level = rep("Local authority", 4),
        new_la_code = rep("E06000001", 4),
        region_code = rep("", 4),
        country_code = rep("", 4),
        ehcplans = c("30", "10", "20", "25")  # 30 under 3, 10 age 3, 20 age 4, 25 age 5
    )
    
    result <- prep_ehcp_agegroup_area_download(mock_data)
    
    # Check that percentages are calculated and are numeric
    expect_true(is.numeric(result[result$code_urn == "E06000001", "pupil_percent_under_3", drop = TRUE]))
    expect_true(is.numeric(result[result$code_urn == "E06000001", "pupil_percent_age_3", drop = TRUE]))
    expect_true(is.numeric(result[result$code_urn == "E06000001", "pupil_percent_age_4", drop = TRUE]))
    expect_true(is.numeric(result[result$code_urn == "E06000001", "pupil_percent_age_5", drop = TRUE]))
    
    # Check that percentages are positive and reasonable (between 0 and 100)
    expect_gt(result[result$code_urn == "E06000001", "pupil_percent_under_3", drop = TRUE], 0)
    expect_lt(result[result$code_urn == "E06000001", "pupil_percent_under_3", drop = TRUE], 100)
})

test_that("prep_ehcp_agegroup_area_download calculates under 5 totals correctly", {
    # Create mock data
    mock_data <- data.frame(
        time_period = rep(202425, 4),
        breakdown_topic = rep("Child or young persons age", 4),
        breakdown = c("under 3", "age 3", "age 4", "age 5"),
        geographic_level = rep("Local authority", 4),
        new_la_code = rep("E06000001", 4),
        region_code = rep("", 4),
        country_code = rep("", 4),
        ehcplans = c("30", "10", "20", "25")
    )
    
    result <- prep_ehcp_agegroup_area_download(mock_data)
    
    # under 5 total should be sum of all age groups
    expect_equal(result[result$code_urn == "E06000001", "number_under_5", drop = TRUE], 85)  # 30+10+20+25
    
    # under 5 percent should be numeric and positive
    under_5_percent <- result[result$code_urn == "E06000001", "pupil_percent_under_5", drop = TRUE]
    expect_true(is.numeric(under_5_percent))
    expect_gt(under_5_percent, 0)
    expect_lt(under_5_percent, 100)
})

test_that("prep_ehcp_agegroup_area_download pivots data to wide format correctly", {
    # Create mock data
    mock_data <- data.frame(
        time_period = rep(202425, 4),
        breakdown_topic = rep("Child or young persons age", 4),
        breakdown = c("under 3", "age 3", "age 4", "age 5"),
        geographic_level = rep("Local authority", 4),
        new_la_code = rep("E06000001", 4),
        region_code = rep("", 4),
        country_code = rep("", 4),
        ehcplans = c("10", "15", "20", "25")
    )
    
    result <- prep_ehcp_agegroup_area_download(mock_data)
    
    # Should have all expected columns
    expected_cols <- c("code_urn", "number_under_3", "number_age_3", "number_age_4", 
                       "number_age_5", "number_under_5", "pupil_percent_under_3", 
                       "pupil_percent_age_3", "pupil_percent_age_4", "pupil_percent_age_5", 
                       "pupil_percent_under_5")
    expect_true(all(expected_cols %in% colnames(result)))
    
    # Should have one row per area
    expect_equal(nrow(result[result$code_urn == "E06000001", ]), 1)
})

test_that("prep_ehcp_agegroup_area_download replaces NAs with -999", {
    # Create mock data with NA values (from suppressed data)
    mock_data <- data.frame(
        time_period = rep(202425, 4),
        breakdown_topic = rep("Child or young persons age", 4),
        breakdown = c("under 3", "age 3", "age 4", "age 5"),
        geographic_level = rep("Local authority", 4),
        new_la_code = rep("E06000002", 4),
        region_code = rep("", 4),
        country_code = rep("", 4),
        ehcplans = c("z", "x", "c", "k")  # All suppressed
    )
    
    result <- prep_ehcp_agegroup_area_download(mock_data)
    
    # All values should be -999, not NA
    expect_false(any(is.na(result)))
    row_data <- result[result$code_urn == "E06000002", ]
    expect_equal(row_data$number_under_3, -999)
    expect_equal(row_data$pupil_percent_under_3, -999)
})

test_that("prep_ehcp_agegroup_area_download returns data frame with correct structure", {
    # Create comprehensive mock data
    mock_data <- data.frame(
        time_period = rep(202425, 4),
        breakdown_topic = rep("Child or young persons age", 4),
        breakdown = c("under 3", "age 3", "age 4", "age 5"),
        geographic_level = rep("Local authority", 4),
        new_la_code = rep("E06000001", 4),
        region_code = rep("", 4),
        country_code = rep("", 4),
        ehcplans = c("10", "15", "20", "25")
    )
    
    result <- prep_ehcp_agegroup_area_download(mock_data)
    
    # Check it's a data frame
    expect_s3_class(result, "data.frame")
    
    # Check all numeric columns are numeric
    numeric_cols <- colnames(result)[colnames(result) != "code_urn"]
    for(col in numeric_cols) {
        expect_true(is.numeric(result[[col]]))
    }
})
