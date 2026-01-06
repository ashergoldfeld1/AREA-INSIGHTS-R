library(testthat)
library(dplyr)
library(mockery)

# -------------------------------------------------------------------
# Mock return data for FSM and SEN prep functions
# -------------------------------------------------------------------

fsm_mock <- tibble(
  code_urn = c("A1", "B2"),
  time_period = 2024,
  time_identifier = "Autumn",
  primary_attendance_perc = c(95, 90),
  secondary_attendance_perc = c(93, 88),
  special_attendance_perc = c(85, 80)
)

sen_mock <- tibble(
  code_urn = c("A1", "B2"),
  time_period = 2024,
  time_identifier = "Autumn",
  primary_attendance_perc = c(70, 60),
  secondary_attendance_perc = c(65, 55),
  special_attendance_perc = c(50, 40)
)

# -------------------------------------------------------------------
# Tests
# -------------------------------------------------------------------

test_that("prep_fsm_sen_attendance renames FSM and SEN columns correctly", {

  stub(prep_fsm_sen_attendance, "prep_attendance_weekly", function(...) fsm_mock)
  stub(prep_fsm_sen_attendance, "prep_attendance_sen", function(...) sen_mock)

  out <- prep_fsm_sen_attendance(
    fsm_data = tibble(),
    sen_data = tibble(),
    term_name = "Autumn"
  )

  expect_true(all(c(
    "primary_attendance_perc_fsm",
    "secondary_attendance_perc_fsm",
    "special_attendance_perc_fsm",
    "primary_attendance_perc_sen",
    "secondary_attendance_perc_sen",
    "special_attendance_perc_sen"
  ) %in% names(out)))
})

test_that("prep_fsm_sen_attendance performs correct left join", {

  stub(prep_fsm_sen_attendance, "prep_attendance_weekly", function(...) fsm_mock)
  stub(prep_fsm_sen_attendance, "prep_attendance_sen", function(...) sen_mock)

  out <- prep_fsm_sen_attendance(
    fsm_data = tibble(),
    sen_data = tibble(),
    term_name = "Autumn"
  )

  expect_equal(nrow(out), 2)
  expect_equal(out$code_urn, c("A1", "B2"))
})

test_that("prep_fsm_sen_attendance keeps only expected output columns", {

  stub(prep_fsm_sen_attendance, "prep_attendance_weekly", function(...) fsm_mock)
  stub(prep_fsm_sen_attendance, "prep_attendance_sen", function(...) sen_mock)

  out <- prep_fsm_sen_attendance(
    fsm_data = tibble(),
    sen_data = tibble(),
    term_name = "Autumn"
  )

  expected_cols <- c(
    "code_urn",
    "time_period",
    "time_identifier",
    "primary_attendance_perc_fsm",
    "secondary_attendance_perc_fsm",
    "special_attendance_perc_fsm",
    "primary_attendance_perc_sen",
    "secondary_attendance_perc_sen",
    "special_attendance_perc_sen"
  )

  expect_identical(names(out), expected_cols)
})

test_that("prep_fsm_sen_attendance merges values correctly", {

  stub(prep_fsm_sen_attendance, "prep_attendance_weekly", function(...) fsm_mock)
  stub(prep_fsm_sen_attendance, "prep_attendance_sen", function(...) sen_mock)

  out <- prep_fsm_sen_attendance(
    fsm_data = tibble(),
    sen_data = tibble(),
    term_name = "Autumn"
  )

  expect_equal(out$primary_attendance_perc_fsm, c(95, 90))
  expect_equal(out$primary_attendance_perc_sen, c(70, 60))
})
