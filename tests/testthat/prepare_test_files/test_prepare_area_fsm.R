library(testthat)
library(dplyr)

# Unit tests for prep_fsm_area_download — build mock DfE FSM input inline
set.seed(2)
n_la <- 153
la_codes <- paste0("L", sprintf("%03d", 1:n_la))

fsm_data <- bind_rows(
    # Local authority records: include both 'known' and 'number' rows per LA
    data.frame(
        time_period = rep(202425, n_la * 2),
        phase_type_grouping = rep("Total", n_la * 2),
        geographic_level = rep("Local authority", n_la * 2),
        country_code = rep(NA_character_, n_la * 2),
        country_name = rep(NA_character_, n_la * 2),
        region_code = rep(NA_character_, n_la * 2),
        region_name = rep(NA_character_, n_la * 2),
        new_la_code = rep(la_codes, each = 2),
        fsm = rep(c(
            "known to be eligible for free school meals (used for FSM in Performance Tables)",
            "number of pupils (used for FSM in Performance Tables)"
        ), n_la),
        headcount = sample(10:2000, n_la * 2, replace = TRUE),
        percent_of_pupils = runif(n_la * 2, 1, 60)
    ),
    # Regional records (8 regions) — include both fsm categories
    data.frame(
        time_period = rep(202425, 8 * 2),
        phase_type_grouping = rep("Total", 8 * 2),
        geographic_level = rep("Regional", 8 * 2),
        country_code = rep(NA_character_, 8 * 2),
        country_name = rep(NA_character_, 8 * 2),
        region_code = rep(paste0("R", sprintf("%02d", 1:8)), each = 2),
        region_name = rep(paste0("Region ", 1:8), each = 2),
        new_la_code = rep(NA_character_, 8 * 2),
        fsm = rep(c(
            "known to be eligible for free school meals (used for FSM in Performance Tables)",
            "number of pupils (used for FSM in Performance Tables)"
        ), 8),
        headcount = sample(1000:5000, 8 * 2, replace = TRUE),
        percent_of_pupils = runif(8 * 2, 1, 60)
    ),
    # National record
    data.frame(
        time_period = 202425,
        phase_type_grouping = "Total",
        geographic_level = "National",
        country_code = "E92000001",
        country_name = "England",
        region_code = NA_character_,
        region_name = NA_character_,
        new_la_code = NA_character_,
        fsm = "known to be eligible for free school meals (used for FSM in Performance Tables)",
        headcount = 100000,
        percent_of_pupils = 15
    )
)

test_that("prep_fsm_area_download returns expected structure and counts", {
    result <- prep_fsm_area_download(fsm_data)

    expect_s3_class(result, "data.frame")
    expect_true(all(c("code_urn", "fsm_number_pupils", "fsm_percent") %in% colnames(result)))
    # Expect LA (153) + regions (8) + national (1) = 162
    expect_equal(length(unique(result$code_urn)), 162)
})
