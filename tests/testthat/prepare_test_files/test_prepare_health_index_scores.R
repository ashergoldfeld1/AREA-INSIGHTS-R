library(testthat)

health_index_raw <- readRDS("../test_data/prep_health_data.RDS")

test_that("Function works as expected", {
    health_index <- prep_health_index_download(health_index_raw)

    expect_equal(health_index[2,4, drop = TRUE], 80.2)
    expect_equal(health_index[10,4, drop = TRUE], 77.5)
    expect_equal(health_index[11,2, drop = TRUE], "East Riding of Yorkshire")

    # Check that ENGLAND was renamed to England
    expect_false("ENGLAND" %in% health_index$area_name)
    expect_true("England" %in% health_index$area_name)

    # Check that Cumbria was duplicated into Cumberland and Westmorland and Furness
    expect_true("Cumberland" %in% health_index$area_name)
    expect_true("Westmorland and Furness" %in% health_index$area_name)

    # Check that manual entries were added
    expect_true("City of London" %in% health_index$area_name)
    expect_true("Isles of Scilly" %in% health_index$area_name)

    # Check that recoded area codes exist
    expect_true("E06000065" %in% health_index$area_code) # Cumberland
    expect_true("E06000066" %in% health_index$area_code) # Westmorland and Furness

    # Check row count
    expect_equal(nrow(health_index), 345)

    # Check column names
    expect_equal(
        colnames(health_index),
        c("area_code", "area_name", "area_type", "health_index_2021")
    )

    # Check that health_index_2021 is numeric
    expect_type(health_index$health_index_2021, "double")
})

test_that("Error Catches", {
    bad_data <- filter(health_index_raw, `Area Code` != "E06000001")
    expect_error(prep_health_index_download(bad_data),
        "Incorrect number of rows, check data")

    bad_data <- health_index_raw 
    bad_data[5,"2021"] <- NA
    expect_error(prep_health_index_download(bad_data),
        "The health index data has NAs: check the source data file.")

})

test_that("Manual entries have placeholder values", {
    health_index <- prep_health_index_download(health_index_raw)

    # City of London and Isles of Scilly should have -999
    manual_entries <- health_index %>%
        filter(area_name %in% c("City of London", "Isles of Scilly"))
    expect_true(all(manual_entries$health_index_2021 == -999))
})

test_that("No unexpected NAs present", {
    health_index <- prep_health_index_download(health_index_raw)
    expect_false(any(is.na(health_index)))
})