library(testthat)

# Create test data fixtures
test_la_codes <- readRDS("../test_data/prep_la_codes_data_2")

test_other_codes <- readRDS("../test_data/prep_la_codes_data_1")

test_that(
    "Function returns expected column names",
    {
        result <- prep_la_codes_download(test_la_codes, test_other_codes)
        expect_true(all(c("la_name", "dfe_code", "ons_code", "ofsted_region") %in% colnames(result)))
    }
)

test_that(
    "Function filters out rows without ofsted_region",
    {
        result <- prep_la_codes_download(test_la_codes, test_other_codes)
        expect_equal(nrow(result), LA_COUNT)  # Test LA should be filtered out
        expect_false(any(result$dfe_code == 999))
    }
)

test_that(
    "Function correctly joins with other_codes data",
    {
        result <- prep_la_codes_download(test_la_codes, test_other_codes)
        expect_equal(result$ofsted_region[result$dfe_code == 330], "West Midlands")
        expect_equal(result$ofsted_region[result$dfe_code == 383], "North East, Yorkshire and The Humber")
    }
)

test_that(
    "Function removes correct_name column",
    {
        result <- prep_la_codes_download(test_la_codes, test_other_codes)
        expect_false("correct_name" %in% colnames(result))
    }
)

test_that(
    "Function handles incorrect number of rows",
    {
        test_la_codes_removed_row <- test_la_codes[-5,]

        expect_error(prep_la_codes_download(test_la_codes_removed_row, test_other_codes),
        "Not all LAs present, check data")
    }
)

test_that(
    "Returns a data frame",
    {
        result <- prep_la_codes_download(test_la_codes, test_other_codes)
        expect_true(inherits(result, "data.frame"))
    }
)

test_that(
    "All required columns exist in output",
    {
        result <- prep_la_codes_download(test_la_codes, test_other_codes)
        required_cols <- c("la_name", "dfe_code", "ons_code", "ofsted_region")
        expect_true(all(required_cols %in% colnames(result)))
    }
)

test_that(
    "No duplicate LA codes in result",
    {
        result <- prep_la_codes_download(test_la_codes, test_other_codes)
        expect_equal(nrow(result), n_distinct(result$dfe_code))
        expect_equal(nrow(result), n_distinct(result$ons_code))
    }
)
