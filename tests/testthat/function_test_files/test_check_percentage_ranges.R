library(testthat)
library(dplyr)

# Source the functions if not already sourced
if (!exists("check_percentage_ranges")) {
    source("./helpers/qa_functions.R")
}

# Test data
valid_data <- data.frame(
    pct1 = c(0, 50, 100, -999),        # Valid: 0-100 or suppressed
    pct2 = c(25.5, 75.2, -999, 0.1),   # Valid with decimals
    pct_edge = c(-999, 0, 100, -999)   # Edge cases
)

invalid_data <- data.frame(
    pct1 = c(150, 50, 100, -999),      # 150 > 100
    pct2 = c(-10, 75, -999, 0),        # -10 < 0 and not suppressed
    pct3 = c(25, -5, 101, -999)        # -5 and 101 invalid
)

data_with_na <- data.frame(
    pct = c(NA, 50, -999)  # NAs should be ignored
)

test_that("check_percentage_ranges passes with valid percentages", {
    result <- check_percentage_ranges(valid_data, c("pct1", "pct2"))
    
    expect_true(result$pass)
    expect_equal(result$n_violations, 0)
    expect_type(result, "list")
    expect_named(result, c("input", "pass", "message", "violations", "n_violations", "percentage_cols", "valid_range"))
})

test_that("check_percentage_ranges fails with out-of-range values", {
    result <- check_percentage_ranges(invalid_data, c("pct1", "pct2", "pct3"))
    
    expect_false(result$pass)
    expect_gt(result$n_violations, 0)  # At least one violation
    expect_type(result, "list")
    expect_s3_class(result$violations, "data.frame")
})

test_that("check_percentage_ranges handles edge cases correctly", {
    result <- check_percentage_ranges(valid_data, "pct_edge")
    
    expect_true(result$pass)  # 0, 100, and -999 are all valid
    expect_equal(result$n_violations, 0)
})

test_that("check_percentage_ranges works with custom ranges", {
    custom_data <- data.frame(

        pct = c(15, 80, -999)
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
        pct = c(25, 75, -555)  # Using -555 as suppression
    )
    
    result <- check_percentage_ranges(
        custom_data, 
        "pct",
        suppressed_indicator = -555
    )
    
    expect_true(result$pass)
    expect_equal(result$n_violations, 0)
})

test_that("check_percentage_ranges ignores NA values", {
    result <- check_percentage_ranges(data_with_na, "pct")
    
    expect_true(result$pass)  # NAs should be ignored
    expect_equal(result$n_violations, 0)
})

test_that("check_percentage_ranges handles single column", {
    result <- check_percentage_ranges(valid_data, "pct1")
    
    expect_true(result$pass)
    expect_equal(result$n_violations, 0)
})

test_that("check_percentage_ranges stops on invalid parameters", {
    expect_error(
        check_percentage_ranges(valid_data, "pct1", min_val = 50, max_val = 40),
        "min_val < max_val"
    )
})

test_that("check_percentage_ranges stops on missing column", {
    expect_error(
        check_percentage_ranges(valid_data, "nonexistent_col"),
        "all\\(percentage_cols %in% colnames\\(dat\\)\\)"
    )
})

test_that("check_percentage_ranges stops on invalid data type", {
    expect_error(
        check_percentage_ranges("not_a_dataframe", "pct1"),
        "is.data.frame\\(dat\\)"
    )
})

test_that("check_percentage_ranges stops on invalid column parameter", {
    expect_error(
        check_percentage_ranges(valid_data, 123),
        "is.character\\(percentage_cols\\)"
    )
})