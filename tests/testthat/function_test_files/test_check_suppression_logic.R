library(testthat)
library(dplyr)

# Source the functions if not already sourced
if (!exists("check_suppression_logic")) {
    source("./helpers/qa_functions.R")
}

# Test data for validation functions
valid_suppression_data <- data.frame(
    count_col = c(0, 15, -999, 100),  # Valid: 0+ or -999
    pct_col = c(25.5, 75.2, -999, 100)  # Valid: 0-100 or -999
)

invalid_suppression_data <- data.frame(
    count_col = c(-1, 5, -999, -50),    # Invalid: -1, 5 (should be suppressed), -50
    pct_col = c(150, 75, -999, -10)     # Invalid: 150 (>100), -10
)

valid_non_negative_data <- data.frame(
    area_code = c("E01000001", "E01000002", "E01000003"),
    count1 = c(0, 10, 25),
    count2 = c(5, 0, 100)
)

invalid_non_negative_data <- data.frame(
    area_code = c("E01000001", "E01000002", "E01000003"),
    count1 = c(-5, 10, 25),     # Has negative value
    count2 = c(5, -1, 100)      # Has negative value
)

valid_percentage_data <- data.frame(
    area_code = c("E01000001", "E01000002", "E01000003", "E01000004"),
    pct1 = c(0, 50, 100, -999),
    pct2 = c(25.5, 75.2, -999, 0.1)
)

invalid_percentage_data <- data.frame(
    area_code = c("E01000001", "E01000002", "E01000003", "E01000004"),
    pct1 = c(150, 50, 100, -999),    # 150 > 100
    pct2 = c(-10, 75.2, -999, 0.1)   # -10 < 0 and not suppressed
)

# Tests for check_suppression_logic
test_that("check_suppression_logic passes with valid data", {
    result <- check_suppression_logic(
        valid_suppression_data, 
        count_cols = "count_col", 
        pct_cols = "pct_col"
    )
    
    expect_true(result$pass)
    expect_equal(result$n_violations, 0)
    expect_type(result, "list")
    expect_named(result, c("input", "pass", "message", "violations", "n_violations"))
})

test_that("check_suppression_logic fails with invalid count data", {
    result <- check_suppression_logic(
        invalid_suppression_data, 
        count_cols = "count_col", 
        pct_cols = "pct_col"
    )
    
    expect_false(result$pass)
    expect_gt(result$n_violations, 0)  # At least one violation
    expect_type(result, "list")
    expect_named(result, c("input", "pass", "message", "violations", "n_violations"))
})

test_that("check_suppression_logic works with custom suppression indicator", {
    custom_data <- data.frame(
        area_code = c("E01000001", "E01000002"),
        counts = c(0, -555),  # Using -555 as suppression
        pcts = c(25, -555)
    )
    
    result <- check_suppression_logic(
        custom_data, 
        count_cols = "counts", 
        pct_cols = "pcts",
        suppressed_indicator = -555
    )
    
    expect_true(result$pass)
    expect_equal(result$n_violations, 0)
})

test_that("check_suppression_logic handles empty column vectors", {
    temp_data <- data.frame(id = 1:3, dummy = c(1, 2, 3))
    
    result <- check_suppression_logic(
        temp_data, 
        count_cols = character(0), 
        pct_cols = character(0)
    )
    
    expect_true(result$pass)
    expect_equal(result$n_violations, 0)
})

# Tests for check_non_negative_values
test_that("check_non_negative_values passes with valid data", {
    result <- check_non_negative_values(valid_non_negative_data, c("count1", "count2"))
    
    expect_true(result$pass)
    expect_equal(result$n_violations, 0)
    expect_type(result, "list")
    expect_named(result, c("input", "pass", "message", "violations", "n_violations", "columns_checked"))
})

test_that("check_non_negative_values fails with negative values", {
    result <- check_non_negative_values(invalid_non_negative_data, c("count1", "count2"))
    
    expect_false(result$pass)
    expect_equal(result$n_violations, 2)  # Two rows have negatives
    expect_type(result, "list")
})

test_that("check_non_negative_values handles single column", {
    result <- check_non_negative_values(valid_non_negative_data, "count1")
    
    expect_true(result$pass)
    expect_equal(result$n_violations, 0)
})

test_that("check_non_negative_values stops on missing column", {
    expect_error(
        check_non_negative_values(valid_non_negative_data, "nonexistent_col"),
        "all\\(columns %in% colnames\\(dat\\)\\)"
    )
})

# Tests for check_percentage_ranges
test_that("check_percentage_ranges passes with valid data", {
    result <- check_percentage_ranges(valid_percentage_data, c("pct1", "pct2"))
    
    expect_true(result$pass)
    expect_equal(result$n_violations, 0)
    expect_type(result, "list")
    expect_named(result, c("input", "pass", "message", "violations", "n_violations", "percentage_cols", "valid_range"))
})

test_that("check_percentage_ranges fails with invalid percentages", {
    result <- check_percentage_ranges(invalid_percentage_data, c("pct1", "pct2"))
    
    expect_false(result$pass)
    expect_gt(result$n_violations, 0)
    expect_type(result, "list")
})

test_that("check_percentage_ranges works with custom ranges", {
    custom_data <- data.frame(
        area_code = c("E01000001", "E01000002"),
        pct = c(15, -999)
    )
    
    result <- check_percentage_ranges(
        custom_data, 
        "pct",
        min_val = 10,
        max_val = 90
    )
    
    expect_true(result$pass)
    expect_equal(result$n_violations, 0)
})

test_that("check_percentage_ranges works with custom suppression indicator", {
    custom_data <- data.frame(
        area_code = c("E01000001", "E01000002"),
        pct = c(25, -555)
    )
    
    result <- check_percentage_ranges(
        custom_data, 
        "pct",
        suppressed_indicator = -555
    )
    
    expect_true(result$pass)
    expect_equal(result$n_violations, 0)
})

test_that("check_percentage_ranges stops on invalid parameters", {
    expect_error(
        check_percentage_ranges(valid_percentage_data, "pct1", min_val = 50, max_val = 40),
        "min_val < max_val"
    )
})

test_that("check_percentage_ranges stops on missing column", {
    expect_error(
        check_percentage_ranges(valid_percentage_data, "nonexistent_col"),
        "all\\(percentage_cols %in% colnames\\(dat\\)\\)"
    )
})