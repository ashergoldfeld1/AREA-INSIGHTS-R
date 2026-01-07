lookedafter_data <- readRDS("../test_data/lookedafter_test_data.RDS")

population_type_name <- "Children looked after on 31 March each year"

test_that("Function filters to latest time_period and correct population_type", {
    result <- prep_lookedafter_area_download(
        lookedafter_data,
        population_type_name
    )

    # Check all LAs present
    expect_length(unique(result$code_urn), 162)
    expect_equal(result[5,2, drop = TRUE], 266)
    expect_equal(result[10,3, drop = TRUE], 119)
    expect_equal(result[4, 3, drop = TRUE], 125)
})

test_that("Function removes excluded codes", {
  result <- prep_lookedafter_area_download(
    lookedafter_data,
    population_type_name
  )

  excluded <- c("E13000001", "E13000002", "E10000006", "E10000021")

  expect_false(any(result$code_urn %in% excluded))
})

test_that("Function errors when NA values remain", {
  # Create a copy with an NA that NA_conversion will not fix
    bad_data <- lookedafter_data  |>
        slice_max(time_period) |>
        filter(
            population_type == population_type_name,
        )
    bad_data$population_estimate[1] <- NA

    expect_error(
        prep_lookedafter_area_download(bad_data, population_type_name),
        "NAs present in the data"
    )

})

test_that("Function errors when row count != N_COUNT", {
  # Create a dataset that will produce fewer rows
  small_data <- lookedafter_data |>
    dplyr::filter(FALSE)  # empty dataset

  expect_error(
    prep_lookedafter_area_download(small_data, population_type_name),
    "Incorrect number of LAs"
  )
})

test_that("Different population_type_name makes an error", {
  expect_error(
    prep_lookedafter_area_download(lookedafter_data, population_type_name = "test")
  )
})

test_that("Output variables have correct classes", {
  result <- prep_lookedafter_area_download(
    lookedafter_data,
    population_type_name
  )

  # Check object type
  expect_s3_class(result, "data.frame")

  # Check required columns exist
  expect_true(all(c("code_urn", "cla_number", "rate_per_10000") %in% names(result)))

  # Check classes
  expect_type(result$code_urn, "character")
  expect_type(result$cla_number, "double")
  expect_type(result$rate_per_10000, "double")
})

