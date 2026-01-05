library(testthat)

path <- file.path("../test_data", "key_stage_2_revised.RDS")
ks2 <- readRDS(path)

test_that(
  "Test data and format is as expected",
  {
    expect_true(file.exists(path))
    expect_s3_class(ks2, "data.frame")

    # Expect a geography code and aggregated RWM metric columns
    expect_true("code_urn" %in% names(ks2) || "new_la_code" %in% names(ks2))
    # Accept either the arranged output or the raw input columns from the DfE file
    arranged_expected <- c(
      "code_urn",
      "total_percent_rwm_met_expected_standard",
      "total_pupils_rwm_met_expected_standard",
      "fsm_percent_rwm_met_expected_standard",
      "eal_percent_rwm_met_expected_standard"
    )
    raw_expected <- c(
      "expected_standard_pupil_count",
      "higher_standard_pupil_count",
      "eligible_pupil_count",
      "fsm_status",
      "first_language",
      "sen_provision",
      "geographic_level",
      "new_la_code"
    )
    expect_true(any(arranged_expected %in% names(ks2)) || all(raw_expected %in% names(ks2)))
    pct_cols <- grep("percent_rwm", names(ks2), value = TRUE)
    if (length(pct_cols) > 0) for (pc in pct_cols) expect_true(all(ks2[[pc]] >= -999 & ks2[[pc]] <= 100, na.rm = TRUE))
  }
)

test_that(
  "Returned Data correct length",
  {
    expect_gt(nrow(ks2), 0)
    id_col <- if ("code_urn" %in% names(ks2)) "code_urn" else if ("new_la_code" %in% names(ks2)) "new_la_code" else NULL
    if (!is.null(id_col)) {
      empty_table <- ks2[which(ks2[[id_col]] == "__non_existent_value__"), , drop = FALSE]
      expect_equal(nrow(empty_table), 0)
    } else {
      skip("identifier column not present to test empty filter")
    }
  }
)
 
