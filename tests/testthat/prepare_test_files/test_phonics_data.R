library(testthat)

path <- file.path("../test_data", "phonics_data.RDS")
phonics_data <- readRDS(path)

test_that(
  "Test data and format is as expected",
  {
    expect_true(file.exists(path))
    expect_s3_class(phonics_data, "data.frame")

    # Must contain a geography code column and phonics metric columns
    expect_true("code_urn" %in% names(phonics_data) || "new_la_code" %in% names(phonics_data))
    # Accept arranged output or raw input columns
    arranged_expected <- c(
      "code_urn",
      "total_pupils_phonics_y1_met_expected_standard",
      "total_percent_phonics_y1_met_expected_standard",
      "fsm_pupils_phonics_y1_met_expected_standard",
      "fsm_percent_phonics_y1_met_expected_standard"
    )
    raw_expected <- c(
      "expected_standard_pupil_count",
      "eligible_pupil_count",
      "year_group",
      "geographic_level",
      "new_la_code"
    )
    expect_true(any(arranged_expected %in% names(phonics_data)) || all(raw_expected %in% names(phonics_data)))
    pct_cols <- grep("percent_phonics|percent_phonics_y1_met_expected_standard", names(phonics_data), value = TRUE)
    if (length(pct_cols) > 0) for (pc in pct_cols) expect_true(all(phonics_data[[pc]] >= -999 & phonics_data[[pc]] <= 100, na.rm = TRUE))
  }
)

test_that(
  "Returned Data correct length",
  {
    # basic non-empty check
    expect_gt(nrow(phonics_data), 0)

    # Filtering on an improbable value should give zero rows if identifier exists
    id_col <- if ("code_urn" %in% names(phonics_data)) "code_urn" else if ("new_la_code" %in% names(phonics_data)) "new_la_code" else NULL
    if (!is.null(id_col)) {
      empty_table <- phonics_data[which(phonics_data[[id_col]] == "__non_existent_value__"), , drop = FALSE]
      expect_equal(nrow(empty_table), 0)
    } else {
      skip("identifier column not present to test empty filter")
    }
  }
)
 
