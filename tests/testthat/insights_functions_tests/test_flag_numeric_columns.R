#' Unit test file for the function flag_numeric_columns() in insights_functions.R file 
library(testthat)

dummy_df <- data.frame(
  id = 1:10,                               # non-numeric flag target (should be ignored)
  score = c(1, 2, 3, 4, 5, 6, 7, 8, 9, 10), # clean numeric
  income = c(10, 20, -999, 40, 50, NA, 70, 80, 90, 100), # includes -999, NA
  group = rep(c("A", "B"), each = 5),     # character column
  exempt_col = c(5, 4, 3, 2, 1, 6, 7, 8, 9, 10) # numeric but will be excluded
)

test_that("flag columns are created only for numeric columns", {

  result <- flag_numeric_columns(dummy_df, exceptions = c("id"))

  expect_true("score_flag" %in% names(result))
  expect_true("income_flag" %in% names(result))

  expect_false("id_flag" %in% names(result))      # test excpetion
  expect_false("group_flag" %in% names(result))   # non-numeric
})

test_that("flags correctly reflect quantile thresholds", {

  result <- flag_numeric_columns(dummy_df)

  # Compute expected quantiles manually
  score_q <- quantile(dummy_df$score, probs = c(0.2, 0.8))

  expected_flags <- ifelse(
    dummy_df$score <= score_q[1], -1,
    ifelse(dummy_df$score >= score_q[2], 1, 0)
  )

  expect_equal(result$score_flag, expected_flags)
})

test_that("-999 values are converted to NA and flagged as -999", {

  result <- flag_numeric_columns(dummy_df)

  idx <- which(dummy_df$income == -999)

  expect_equal(result$income_flag[idx], -999)
})

test_that("NA values in numeric columns produce -999 flags", {

  result <- flag_numeric_columns(dummy_df)

  idx <- which(is.na(dummy_df$income))

  expect_equal(result$income_flag[idx], -999)
})

test_that("exception columns are not flagged", {

  result <- flag_numeric_columns(
    dummy_df,
    exceptions = "exempt_col"
  )

  expect_false("exempt_col_flag" %in% names(result))
})

test_that("returned object preserves original data frame columns", {

  result <- flag_numeric_columns(dummy_df)

  expect_true(all(names(dummy_df) %in% names(result)))
})

test_that("custom quantile probabilities are respected", {

  result <- flag_numeric_columns(
    dummy_df,
    probs = c(0.1, 0.9)
  )

  q <- quantile(dummy_df$score, probs = c(0.1, 0.9))

  expected <- ifelse(
    dummy_df$score <= q[1], -1,
    ifelse(dummy_df$score >= q[2], 1, 0)
  )

  expect_equal(result$score_flag, expected)
})

