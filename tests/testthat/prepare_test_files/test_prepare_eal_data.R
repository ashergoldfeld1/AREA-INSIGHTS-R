library(testthat)
library(dplyr)

# Unit tests for prep_eal_download — create mock DfE-style input inline
set.seed(1)
n_la <- 153
la_codes <- paste0("L", sprintf("%03d", 1:n_la))

eal_data <- bind_rows(
    # Local authority rows (one per LA)
    data.frame(
        time_period = rep(202425, n_la),
        phase_type_grouping = rep("Total", n_la),
        ethnicity_minor = rep("Total", n_la),
        language = rep("Known or believed to be other than English", n_la),
        geographic_level = rep("Local authority", n_la),
        new_la_code = la_codes,
        headcount = sample(10:1000, n_la, replace = TRUE),
        percent_of_pupils = runif(n_la, 1, 50)
    ),
    # Regional rows (8 regions, provide both language levels)
    data.frame(
        time_period = rep(202425, 16),
        phase_type_grouping = rep("Total", 16),
        ethnicity_minor = rep("Total", 16),
        language = rep(c("Known or believed to be other than English", "Total"), 8),
        geographic_level = rep("Regional", 16),
        region_code = rep(paste0("R", sprintf("%02d", 1:8)), each = 2),
        headcount = sample(1000:5000, 16, replace = TRUE),
        percent_of_pupils = runif(16, 1, 50)
    ),
    # National row
    data.frame(
        time_period = 202425,
        phase_type_grouping = "Total",
        ethnicity_minor = "Total",
        language = "Known or believed to be other than English",
        geographic_level = "National",
        country_code = "E92000001",
        headcount = 100000,
        percent_of_pupils = 10
    )
)

test_that("prep_eal_download returns expected structure and values", {
    result <- prep_eal_download(eal_data)

    expect_s3_class(result, "data.frame")
    expect_true("code_urn" %in% colnames(result))
    expect_true("eal_number" %in% colnames(result))
    expect_true("eal_percent" %in% colnames(result))
    expect_false(any(is.na(result$eal_percent)))
})
