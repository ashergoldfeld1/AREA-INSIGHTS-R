test_that("prep_attendance_weekly filters to max time_period and excludes Total", {
  df <- tibble(
    time_period = c(2023, 2023, 2024),
    time_identifier = c("Week 1", "Week 1", "Week 1"),
    education_phase = c("Primary", "Total", "Primary"),
    free_school_meals_indicator = "FSM eligible",
    attendance_perc = "95",
    overall_attendance = "95",
    possible_sessions = "100",
    geographic_level = "National",
    country_code = "E92000001",
    region_code = "E12000007",
    new_la_code = "E10000020"
  )

  out <- prep_attendance_weekly(df, time_id = "Week 1")

  expect_true(all(out$time_period == 2024))
  expect_false(any(grepl("total", names(out), ignore.case = TRUE)))
})

test_that("prep_attendance_weekly resolves time_id = 'Weekly' to max week number", {
  df <- tibble(
    time_period = 2024,
    time_identifier = c("Week 1", "Week 2", "Week 3"),
    education_phase = "Primary",
    free_school_meals_indicator = "FSM eligible",
    attendance_perc = "90",
    overall_attendance = "90",
    possible_sessions = "100",
    geographic_level = "National",
    country_code = "E92000001",
    region_code = "E12000007",
    new_la_code = "E10000020"
  )

  out <- prep_attendance_weekly(df, time_id = "Weekly")

  expect_true(unique(out$time_identifier) == "Week 3")
})

test_that("prep_attendance_weekly converts non-numeric attendance fields to -999", {
  df <- tibble(
    time_period = 2024,
    time_identifier = "Week 1",
    education_phase = "Primary",
    free_school_meals_indicator = "FSM eligible",
    attendance_perc = "bad",
    overall_attendance = "bad",
    possible_sessions = "bad",
    geographic_level = "National",
    country_code = "E92000001",
    region_code = "E12000007",
    new_la_code = "E10000020"
  )

  out <- prep_attendance_weekly(df, time_id = "Week 1")

  expect_equal(out$primary_attendance_perc, -999)
})

test_that("prep_attendance_weekly combines NE + Y&H into E12000099", {
  df <- tibble(
    time_period = 2024,
    time_identifier = "Week 1",
    education_phase = "Primary",
    free_school_meals_indicator = "FSM eligible",
    attendance_perc = "90",
    overall_attendance = c("50", "50"),
    possible_sessions = c("100", "100"),
    geographic_level = "Regional",
    region_code = c("E12000001", "E12000003"),
    country_code = NA,
    new_la_code = "E10000020"
  )

  out <- prep_attendance_weekly(df, time_id = "Week 1")

  expect_true("E12000099" %in% out$code_urn)
})

test_that("prep_attendance_weekly assigns correct code_urn by geographic level", {
  df <- tibble(
    time_period = 2024,
    time_identifier = "Week 1",
    education_phase = "Primary",
    free_school_meals_indicator = "FSM eligible",
    attendance_perc = "90",
    overall_attendance = "90",
    possible_sessions = "100",
    geographic_level = c("Local authority", "Regional", "National"),
    new_la_code = c("LA001", NA, NA),
    region_code = c(NA, "E12000002", NA),
    country_code = c(NA, NA, "E92000001")
  )

  out <- prep_attendance_weekly(df, time_id = "Week 1")

  expect_setequal(out$code_urn, c("LA001", "E12000002", "E92000001"))
})
