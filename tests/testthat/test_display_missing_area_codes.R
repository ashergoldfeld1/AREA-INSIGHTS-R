library(testthat)
library(odbc)
library(dplyr)
library(dplyr)
library(glue)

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

test_that(
    "Pass displays correctly",
    {
        table_rows <- nrow(la_region_nat_codes)
        result <- check_missing_area_codes(la_region_nat_codes, "ons_code", "la_national_region")
        expect_output(
            display_missing_area_codes(result),
            "PASS"
        )
        expect_output(
            display_missing_area_codes(result),
            glue("Found {table_rows}")
        )
    }
)

test_that(
    "Fail displays correctly",
    {
        table_rows <- nrow(la_mismatch)
        result <- check_missing_area_codes(la_mismatch, "ons_code", "la_national_region")
        expect_output(
            display_missing_area_codes(result),
            "FAIL"
        )
        expect_output(
            display_missing_area_codes(result),
            "Extra Codes"
        )
        expect_output(
            display_missing_area_codes(result),
            "43"
        )
        expect_output(
            display_missing_area_codes(result),
            glue("Found {table_rows}")
        )
    }
)

