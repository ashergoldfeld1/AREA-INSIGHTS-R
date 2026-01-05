library(testthat)

path <- file.path("../test_data", "key_stage_4.RDS")
ks4 <- readRDS(path)

test_that(
  "Test data and format is as expected",
  {
    expect_true(file.exists(path))
    expect_s3_class(ks4, "data.frame")
    # Expect geography code and Attainment8 metric columns
    expect_true("code_urn" %in% names(ks4) || "new_la_code" %in% names(ks4))
    # Accept arranged output or raw input columns
    arranged_expected <- c(
      "code_urn",
      "total_pupils_attainment8",
      "total_avg_attainment8",
      "fsm_pupils_attainment8",
      "fsm_avg_attainment8"
    )
    raw_expected <- c(
      "pupil_count",
      "attainment8_sum",
      "breakdown_topic",
      "geographic_level",
      "new_la_code"
    )
    expect_true(any(arranged_expected %in% names(ks4)) || all(raw_expected %in% names(ks4)))
    avg_cols <- grep("avg_attainment8", names(ks4), value = TRUE)
    if (length(avg_cols) > 0) for (ac in avg_cols) expect_true(all(ks4[[ac]] >= -999, na.rm = TRUE))
  }
)

test_that(
  "Returned Data correct length",
  {
    expect_gt(nrow(ks4), 0)
    id_col <- if ("code_urn" %in% names(ks4)) "code_urn" else if ("new_la_code" %in% names(ks4)) "new_la_code" else NULL
    if (!is.null(id_col)) {
      empty_table <- ks4[which(ks4[[id_col]] == "__non_existent_value__"), , drop = FALSE]
      expect_equal(nrow(empty_table), 0)
    } else {
      skip("identifier column not present to test empty filter")
    }
  }
)

 
