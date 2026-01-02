library(testthat)

# Load test data
pp_data <- readRDS("../test_data/prep_pp_data.RDS")

test_that("prep_pp_area_download returns expected structure", {

    result <- prep_pp_area_download(pp_data)

    # Basic structure checks
    expect_s3_class(result, "data.frame")

    expected_cols <- c(
        "ons_code",
        "la_name.x",
        "n_pupils",
        "pp_eligible_total",
        "deprivation_pp_eligible_primary",
        "deprivation_pp_eligible_secondary",
        "dep_pp_percent_primary",
        "dep_pp_percent_secondary",
        "pp_percent_total"
    )

    expect_true(all(expected_cols %in% names(result)))
})

test_that("prep_pp_area_download computes correct percentages", {

    result <- prep_pp_area_download(pp_data)

    # Pick a known LA from your test data
    row <- result[result$la_name.x == "Some LA Name", ]

    # Manually compute expected values
    expected_primary <- janitor::round_half_up(
        row$deprivation_pp_eligible_primary / pp_data$`Number of Primary pupils on roll`[pp_data$`Local Authority Name` == "Some LA Name"] * 100,
        5
    )

    expected_secondary <- janitor::round_half_up(
        row$deprivation_pp_eligible_secondary / pp_data$`Number of Secondary pupils on roll`[pp_data$`Local Authority Name` == "Some LA Name"] * 100,
        5
    )

    expected_total <- janitor::round_half_up(
        row$pp_eligible_total / row$n_pupils * 100,
        5
    )

    expect_equal(row$dep_pp_percent_primary, expected_primary)
    expect_equal(row$dep_pp_percent_secondary, expected_secondary)
    expect_equal(row$pp_percent_total, expected_total)
})

test_that("prep_pp_area_download replaces NA numeric values with -999", {

    # Create a copy with NAs injected
    pp_data_na <- pp_data
    pp_data_na$`Total pupils eligible for the Pupil Premium`[1] <- NA

    result <- prep_pp_area_download(pp_data_na)

    expect_true(any(result$pp_eligible_total == -999))
})

test_that("prep_pp_area_download errors when row count mismatch", {

    pp_data <- pp_data[-c(1:10),]
    expect_error(prep_pp_area_download(pp_data), "URNs missing")
})
