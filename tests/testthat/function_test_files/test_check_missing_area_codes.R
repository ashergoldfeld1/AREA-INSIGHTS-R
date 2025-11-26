library(odbc)
library(DBI)
library(dplyr)
library(testthat)

ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")
la_region_nat_codes <- tbl(
        ai_staging_db, I("dbo._la_region_national_ons_codes")) |>
    collect()

la_rows <- la_region_nat_codes |>
    filter(type == "LA") |>
    nrow()
la_mismatch <- la_region_nat_codes |>
    filter(type == "LA") |>
    slice_sample(n = la_rows - 10) |>
    add_row(ons_code = "43", name = "test", type = "LA")

column_mismatch <- data.frame(code = 1:3)

test_that(
    "Matching area codes passes",
    {
        result_all <- check_missing_area_codes(la_region_nat_codes, "ons_code", "la_national_region")
        expect_true(result_all$pass)
        expect_type(result_all, "list")
        expect_named(
            result_all,
            c("pass", "missing", "extra", "n_expected", "n_found")
        )
        expect_equal(result_all$n_expected, result_all$n_found)
        expect_equal(result_all$missing, character(0))
        expect_equal(result_all$extra, character(0))

        result_la <-
            check_missing_area_codes(
                la_region_nat_codes |>
                    filter(type == "LA"),
                    "ons_code",
                    "la"
                )
        expect_true(result_la$pass)
        expect_type(result_la, "list")
                expect_named(
            result_la,
            c("pass", "missing", "extra", "n_expected", "n_found")
        )
        expect_equal(result_la$n_expected, result_la$n_found)
        expect_equal(result_la$missing, character(0))
        expect_equal(result_la$extra, character(0))
        
        result_la_nat <-
            check_missing_area_codes(
                la_region_nat_codes |>
                    filter(type %in% c("LA", "National")),
                    "ons_code",
                    "la_national"
                )
        expect_true(result_la_nat$pass)
        expect_type(result_la_nat, "list")
                expect_named(
            result_la_nat,
            c("pass", "missing", "extra", "n_expected", "n_found")
        )
        expect_equal(result_la_nat$n_expected, result_la_nat$n_found)
        expect_equal(result_la_nat$missing, character(0))
        expect_equal(result_la_nat$extra, character(0))
    }
)

test_that(
    "Mismatches cause a fail",
    {
        result <- check_missing_area_codes(la_mismatch, "ons_code", "la")
        
        expect_false(result$pass)
        expect_equal(result$n_expected, la_rows)
        expect_equal(result$n_found, la_rows - 9)

        # Missing rows
        expect_equal(length(result$missing), 10)
        
        # Extra rows
        expect_equal(length(result$extra), 1)
        expect_equal(result$extra, "43")
    }
)

test_that(
    "Stop on incorrect arguments",
    {
        expect_error(
            check_missing_area_codes(la_mismatch, "ons_code", "local_authority"),
            "'mode' must contain one of 'la', 'national', 'region' or 'msoa'"
        )
        expect_error(
            check_missing_area_codes(column_mismatch, "ons_code", "la"),
            "'id_col' is not a column in in 'data'"
        )
        expect_error(
            check_missing_area_codes(c(1, 2, 3), "ons_code", "la"),
            "'data' must be a data.frame or tibble"
        )
        expect_error(
            check_missing_area_codes(la_mismatch, 13, "la"),
            "'id_col' and 'mode' must be string"
        )
        expect_error(
            check_missing_area_codes(la_mismatch, "ons_code", 13),
            "'id_col' and 'mode' must be string"
        )
        expect_error(
            check_missing_area_codes(la_mismatch, "ons_code", " nationla"),
            "'mode' must contain one of 'la', 'national', 'region' or 'msoa'"
        )
    }
)
