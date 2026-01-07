lookedafter_agegroup_data <- readRDS("../test_data/lookedafter_ag_data.RDS")

test_that("Function filters to latest time_period and correct breakdowns", {
  result <- prep_lookedafter_agegroup_download(lookedafter_agegroup_data)

  # Only latest time_period should remain
  expect_length(unique(result$code_urn), N_COUNT)

  # Age groups should be pivoted into columns
  expected_age_groups <- c(
    "under_1_year",
    "1_to_4_years",
    "5_to_9_years",
    "10_to_15_years",
    "16_years_and_over"
  )

  for (ag in expected_age_groups) {
    expect_true(any(grepl(ag, names(result))))
  }
})

test_that("Function aggregates children_count correctly", {
  # Recreate expected aggregation manually
  latest_tp <- max(lookedafter_agegroup_data$time_period)

  expected <- lookedafter_agegroup_data |>
    filter(
      time_period == latest_tp,
      characteristic == "Age group",
      breakdown %in% c(
        "Under 1 year", "1 to 4 years", "5 to 9 years",
        "10 to 15 years", "16 years and over"
      ),
      !(geographic_level == "Regional" &
          region_name %in% c("Inner London", "Outer London"))
    ) |>
    mutate(
      children_count = NA_conversion(children_count),
      code_urn = combine_yorkshire_NE_regions(case_when(
        geographic_level == "Local authority" ~ new_la_code,
        geographic_level == "Regional" ~ region_code,
        geographic_level == "National" ~ country_code
      ))
    ) |>
    group_by(code_urn, breakdown) |>
    summarise(children_count = sum(children_count), .groups = "drop") |>
    filter(!code_urn %in% c("E12000003", "E12000001", "E10000006", "E10000021"))

  result <- prep_lookedafter_agegroup_download(lookedafter_agegroup_data)

  # Check that aggregated children_count values appear in the wide output
  for (i in seq_len(nrow(expected))) {
    row <- expected[i, ]
    ag <- str_replace_all(tolower(row$breakdown), "[:space:]", "_")
    colname <- paste0("children_count_", ag)

    expect_equal(
      result[[colname]][result$code_urn == row$code_urn],
      row$children_count
    )
  }
})

test_that("Function calculates pupil_percent correctly", {
  result <- prep_lookedafter_agegroup_download(lookedafter_agegroup_data)

  # Pick one LA and one age group to test
  la <- result$code_urn[1]

  # Extract raw inputs
  raw <- lookedafter_agegroup_data |>
    filter(
      time_period == max(time_period),
      characteristic == "Age group",
      new_la_code == la
    )

  # Extract population data
  pop <- get_population_data() |>
    filter(area_code == la)

  # Compute expected percent for "Under 1 year"
  cc <- raw$children_count[raw$breakdown == "Under 1 year"] |> NA_conversion()
  expected_percent <- round_half_up((cc / pop$age_0_population) * 100, 5)

  expect_equal(
    result$pupil_percent_under_1_year[result$code_urn == la],
    expected_percent
  )
})

test_that("Function errors when row count != 5 * N_COUNT before join", {
  # Remove all rows to force failure
  bad_data <- lookedafter_agegroup_data |> filter(FALSE)

  expect_error(
    prep_lookedafter_agegroup_download(bad_data),
    "Incorrect number of LAs"
  )
})

test_that("Function errors when NA values remain before join", {
  bad_data <- lookedafter_agegroup_data |> 
    slice_max(time_period) |>
    filter(
        characteristic == "Age group",
        breakdown %in% c("Under 1 year", "1 to 4 years", "5 to 9 years", "10 to 15 years", "16 years and over"),
        !(geographic_level == "Regional" & region_name %in% c("Inner London", "Outer London"))
    )
  bad_data$children_count[1] <- NA

  expect_error(
    prep_lookedafter_agegroup_download(bad_data),
    "NAs present in the data"
  )
})


test_that("Output has correct classes", {
  result <- prep_lookedafter_agegroup_download(lookedafter_agegroup_data)

  expect_s3_class(result, "data.frame")
  expect_type(result$code_urn, "character")

  # All children_count_* columns numeric
  cc_cols <- grep("^children_count_", names(result), value = TRUE)
  for (col in cc_cols) expect_type(result[[col]], "double")

  # All pupil_percent_* columns numeric
  pp_cols <- grep("^pupil_percent_", names(result), value = TRUE)
  for (col in pp_cols) expect_type(result[[col]], "double")
})

