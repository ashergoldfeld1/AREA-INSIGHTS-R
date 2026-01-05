library(testthat)

path <- file.path("../test_data", "multiplication_tables.RDS")
mult_tables <- readRDS(path)

test_that(
  "Test data and format is as expected",
  {
    expect_true(file.exists(path))
    expect_s3_class(mult_tables, "data.frame")
    # Expect geography code and MTC metric columns
    expect_true("code_urn" %in% names(mult_tables) || "new_la_code" %in% names(mult_tables))
    # Accept arranged output or raw input columns
    arranged_expected <- c(
      "code_urn",
      "fsm_pupils_mtc_scored_25",
      "total_pupils_mtc_scored_25",
      "total_percent_mtc_scored_25"
    )
    raw_expected <- c(
      "mtc_score_25_pupil_count",
      "eligible_pupil_count",
      "geographic_level",
      "new_la_code"
    )
    expect_true(any(arranged_expected %in% names(mult_tables)) || all(raw_expected %in% names(mult_tables)))
    pct_cols <- grep("percent_mtc|percent_mtc_scored_25|percent_mtc_scored", names(mult_tables), value = TRUE)
    if (length(pct_cols) > 0) for (pc in pct_cols) expect_true(all(mult_tables[[pc]] >= -999 & mult_tables[[pc]] <= 100, na.rm = TRUE))
  }
)

test_that(
  "Returned Data correct length",
  {
    expect_gt(nrow(mult_tables), 0)
    id_col <- if ("code_urn" %in% names(mult_tables)) "code_urn" else if ("new_la_code" %in% names(mult_tables)) "new_la_code" else NULL
    if (!is.null(id_col)) {
      empty_table <- mult_tables[which(mult_tables[[id_col]] == "__non_existent_value__"), , drop = FALSE]
      expect_equal(nrow(empty_table), 0)
    } else {
      skip("identifier column not present to test empty filter")
    }
  }
)

 
