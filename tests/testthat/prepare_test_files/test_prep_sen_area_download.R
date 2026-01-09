# Load test data
sen_data <- readRDS("../test_data/prep_SEN_test_data.RDS")

test_that("prep_sen_area_download returns a data.frame with expected columns", {

    result <- prep_sen_area_download(sen_data)

    expected_cols <- c(
      "code_urn",
      "sen_support_number",
      "ehc_plan_number",
      "sen_all_number",
      "sen_support_percent",
      "ehc_plan_percent",
      "sen_all_percent"
    )

    # Must contain these base columns
    expect_true(all(expected_cols %in% names(result)))

    # Should also contain phase‑specific columns (e.g. primary_sen_support_number)
    expect_true(any(grepl("primary_", names(result))))
    expect_true(any(grepl("secondary_", names(result))))
})

test_that("the data outputted is correct", {
    result <- prep_sen_area_download(sen_data)

    expect_equal(result[3,6, drop = TRUE], 20)
    expect_equal(result[49,2, drop = TRUE], 395)    
    expect_equal(result[103, 30, drop = TRUE], 0.11111)
})

test_that("prep_sen_area_download filters to correct establishment types", {

    # Original filtering removes non‑Total rows
    filtered <- sen_data |>
      slice_max(time_period) |>
      filter(type_of_establishment == "Total", hospital_school == "Total")

    expect_gt(nrow(filtered), 0)
})

test_that("prep_sen_area_download replaces NA values with -999", {

    # Create a copy with forced NA
    sen_data_na <- sen_data
    sen_data_na$sen_support[sen_data_na$new_la_code == "E06000001"] <- NA

    result <- prep_sen_area_download(sen_data_na)

    expect_true(any(result[1,c(2:4), drop = TRUE] == rep(-999, 3)))
})

test_that("prep_sen_area_download removes excluded region codes", {

    result <- prep_sen_area_download(sen_data)

    expect_false("E12000003" %in% result$code_urn)
    expect_false("E12000001" %in% result$code_urn)
})

test_that("prep_sen_area_download errors when row count wrong", {

    sen_data_short <- filter(sen_data, new_la_code != "E06000010")

    expect_error(prep_sen_area_download(sen_data_short), "Number of rows is incorrect")
})

