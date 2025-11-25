library(testthat)

# Create test data fixtures
test_la_codes <- data.frame(
    `English local authority (LA) name` = c("Birmingham", "Leeds", "Manchester", "Test LA"),
    `Get Information about Schools (GIAS) local authority (LA) code` = c(330, 383, 352, 999),
    `Office for National Statistics (ONS) local authority (LA) code (also known as Government Statistical Service (GSS) local authority (LA) code on GIAS)` = c("E08000025", "E08000035", "E08000003", "E99999999"),
    check.names = FALSE
)

test_other_codes <- data.frame(
    dfe_code = c(330, 383, 352),
    ons_code = c("E08000025", "E08000035", "E08000003"),
    correct_name = c("Birmingham", "Leeds", "Manchester"),
    ofsted_region = c("West Midlands", "North East, Yorkshire and the Humber", "North West")
)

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
        expect_equal(nrow(result), 3)  # Test LA should be filtered out
        expect_false(any(result$dfe_code == 999))
    }
)

test_that(
    "Function correctly joins with other_codes data",
    {
        result <- prep_la_codes_download(test_la_codes, test_other_codes)
        expect_equal(result$ofsted_region[result$dfe_code == 330], "West Midlands")
        expect_equal(result$ofsted_region[result$dfe_code == 383], "North East, Yorkshire and the Humber")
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
    "Function handles NA values correctly",
    {
        # Test with NA in ofsted_region - should be filtered out
        test_other_codes_with_na <- test_other_codes
        test_other_codes_with_na$ofsted_region[1] <- NA
        
        result <- prep_la_codes_download(test_la_codes, test_other_codes_with_na)
        expect_false(any(result$dfe_code == 330))  # Birmingham should be filtered out
        expect_equal(nrow(result), 2)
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

test_that(
    "Function handles empty data frames",
    {
        empty_la_codes <- test_la_codes[0, ]
        result <- prep_la_codes_download(empty_la_codes, test_other_codes)
        expect_equal(nrow(result), 0)
    }
)
