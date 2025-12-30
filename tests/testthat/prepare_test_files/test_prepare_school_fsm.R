library(testthat)

# Unit tests for prep_fsm_school_download — small mock provider data
school_fsm <- data.frame(
    URN = c(101010, 101011, 101012),
    time_period = rep(202425, 3),
    stringsAsFactors = FALSE
)

# Provide lowercase 'urn' column expected by prep_fsm_school_download
school_fsm$urn <- as.integer(school_fsm$URN)

# Add the exact column names the function expects
school_fsm[["number of pupils known to be eligible for free school meals (Performance Tables)"]] <- c("10", "z", "5")
school_fsm[["% of pupils known to be eligible for free school meals (Performance Tables)"]] <- c("5", "z", "2.5")

test_that("prep_fsm_school_download returns provider-level FSM columns", {
    result <- prep_fsm_school_download(school_fsm)

    expect_s3_class(result, "data.frame")
    expect_true(all(c("code_urn", "fsm_number_pupils", "fsm_percent") %in% colnames(result)))
    expect_true(is.character(result$code_urn))
    expect_true(is.numeric(result$fsm_number_pupils) || all(is.na(result$fsm_number_pupils)))
})
