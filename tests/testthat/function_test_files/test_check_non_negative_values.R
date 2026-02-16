library(testthat)
library(dplyr)

# Source the functions if not already sourced
if (!exists("check_non_negative_values")) {
    source("./helpers/qa_functions.R")
}

# Test data
valid_data <- data.frame(
    count1 = c(0, 10, 25, 100),
    count2 = c(5, 0, 50, 75),
    mixed_col = c(NA, 15, 0, 20)  # With NAs
)

invalid_data <- data.frame(
    count1 = c(-5, 10, 25, 100),     # Has negative
    count2 = c(5, -1, 50, -10),      # Has negatives
    valid_col = c(0, 5, 10, 15)      # All valid
)

test_that("check_non_negative_values passes with all positive values", {
    result <- check_non_negative_values(valid_data, c("count1", "count2"))
    
    expect_true(result$pass)
    expect_equal(result$n_violations, 0)
    expect_type(result, "list")
    expect_named(result, c("input", "pass", "message", "violations", "n_violations", "columns_checked"))
})

test_that("check_non_negative_values fails with negative values", {
    result <- check_non_negative_values(invalid_data, c("count1", "count2"))
    
    expect_false(result$pass)
    expect_gt(result$n_violations, 0)  # At least one violation
    expect_type(result, "list")
    expect_s3_class(result$violations, "data.frame")
})

test_that("check_non_negative_values handles single column", {
    result <- check_non_negative_values(invalid_data, "valid_col")
    
    expect_true(result$pass)
    expect_equal(result$n_violations, 0)
})

test_that("check_non_negative_values ignores NA values", {
    result <- check_non_negative_values(valid_data, "mixed_col")
    
    expect_true(result$pass)  # NAs should not count as violations
    expect_equal(result$n_violations, 0)
})

test_that("check_non_negative_values stops on missing column", {
    expect_error(
        check_non_negative_values(valid_data, "nonexistent_col"),
        "all\\(columns %in% colnames\\(dat\\)\\)"
    )
})

test_that("check_non_negative_values stops on invalid data type", {
    expect_error(
        check_non_negative_values("not_a_dataframe", "count1"),
        "is.data.frame\\(dat\\)"
    )
})

test_that("check_non_negative_values stops on invalid column parameter", {
    expect_error(
        check_non_negative_values(valid_data, 123),
        "is.character\\(columns\\)"
    )
})