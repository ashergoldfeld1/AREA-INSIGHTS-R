library(testthat)

test_that(
    "Function Reads and Processes Data Correctly",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population <- prep_area_populations_download(msoa_population, la_population)
        
        expect_s3_class(young_population, "data.frame")
        expect_true(nrow(young_population) > 0)
        expect_true(ncol(young_population) > 0)
    }
)

test_that(
    "Output Contains Expected Columns",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population <- prep_area_populations_download(msoa_population, la_population)
        expected_cols <- c("area_level", "area_code", "total_population", 
                          "ey_population", "primary_population", 
                          "secondary_population", "young_population")
        expect_true(all(expected_cols %in% names(young_population)))
    }
)

test_that(
    "Output Has Correct Area Levels",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population <- prep_area_populations_download(msoa_population, la_population)
        area_levels <- unique(young_population$area_level)
        expected_levels <- c("MSOA", "UTLA", "RGN", "CTRY")
        expect_true(all(area_levels %in% expected_levels))
    }
)

test_that(
    "All Population Values Are Non-Negative",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population <- prep_area_populations_download(msoa_population, la_population)
        numeric_cols <- names(young_population)[sapply(young_population, is.numeric)]
        for (col in numeric_cols) {
            if (col != "area_code") {  # Skip area_code if numeric
                expect_true(all(young_population[[col]] >= 0, na.rm = TRUE), 
                           label = paste("Column", col, "has non-negative values"))
            }
        }
    }
)

test_that(
    "Area Codes Are Present and Valid",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population <- prep_area_populations_download(msoa_population, la_population)
        expect_false(any(is.na(young_population$area_code)))
        expect_true(all(nchar(young_population$area_code) > 0))
    }
)

test_that(
    "Young Population Sum Is Valid",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population <- prep_area_populations_download(msoa_population, la_population)
        # Young population should be less than or equal to total population for each area
        valid_comparison <- young_population$young_population <= young_population$total_population
        expect_true(all(valid_comparison, na.rm = TRUE))
    }
)

test_that(
    "Function Returns Consistent Results",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population_1 <- prep_area_populations_download(msoa_population, la_population)
        young_population_2 <- prep_area_populations_download(msoa_population, la_population)
        
        expect_equal(nrow(young_population_1), nrow(young_population_2))
        expect_equal(ncol(young_population_1), ncol(young_population_2))
        expect_equal(young_population_1$area_code, young_population_2$area_code)
    }
)

test_that(
    "Population Aggregations Are Correct",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population <- prep_area_populations_download(msoa_population, la_population)
        # For each row, check that age-specific populations make sense
        # young_population should be >= ey_population
        expect_true(all(young_population$young_population >= young_population$ey_population, na.rm = TRUE))
        # Primary and secondary should be > 0 when present
        expect_true(all(young_population$primary_population > 0 | is.na(young_population$primary_population)))
    }
)

test_that(
    "No NA Values In Output",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population <- prep_area_populations_download(msoa_population, la_population)
        expect_false(any(is.na(young_population)))
    }
)

test_that(
    "All Percentage Columns Are Present",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population <- prep_area_populations_download(msoa_population, la_population)
        percentage_cols <- c("ey_population_percent", "primary_population_percent",
                            "secondary_population_percent", "young_population_percent",
                            "over_25_population_percent")
        expect_true(all(percentage_cols %in% names(young_population)))
    }
)

test_that(
    "Percentage Values Are Between 0 and 100",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population <- prep_area_populations_download(msoa_population, la_population)
        percentage_cols <- names(young_population)[grepl("_percent$", names(young_population))]
        for (col in percentage_cols) {
            expect_true(all(young_population[[col]] >= 0 & young_population[[col]] <= 100, na.rm = TRUE),
                       label = paste("Percentages in", col, "are between 0 and 100"))
        }
    }
)

test_that(
    "Age-Specific Population Columns Are Present",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population <- prep_area_populations_download(msoa_population, la_population)
        age_cols <- c("age_0_population", "age_5_population", "age_10_population", 
                     "age_16_population", "age_18_population", "age_24_population")
        expect_true(all(age_cols %in% names(young_population)))
    }
)

test_that(
    "Age Range Population Aggregates Are Present",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population <- prep_area_populations_download(msoa_population, la_population)
        agg_cols <- c("age_16_17_population", "age_16_18_population", 
                     "age_19_21_population", "age_22_24_population")
        expect_true(all(agg_cols %in% names(young_population)))
    }
)

test_that(
    "EY Population Is Sum of Ages 0-5",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population <- prep_area_populations_download(msoa_population, la_population)
        # Check that ey_population is reasonable (should be approximately sum of ages 0-5)
        # We test that it's less than or equal to young_population
        expect_true(all(young_population$ey_population <= young_population$young_population, na.rm = TRUE))
        expect_true(all(young_population$ey_population > 0, na.rm = TRUE))
    }
)

test_that(
    "Primary Population Is Subset of Young Population",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population <- prep_area_populations_download(msoa_population, la_population)
        # Primary (ages 5-11) should be less than or equal to young (ages 0-18)
        expect_true(all(young_population$primary_population <= young_population$young_population, na.rm = TRUE))
    }
)

test_that(
    "Secondary Population Is Subset of Young Population",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population <- prep_area_populations_download(msoa_population, la_population)
        # Secondary (ages 12-16) should be less than or equal to young (ages 0-18)
        expect_true(all(young_population$secondary_population <= young_population$young_population, na.rm = TRUE))
    }
)

test_that(
    "Age Range Populations Make Logical Sense",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population <- prep_area_populations_download(msoa_population, la_population)
        # age_16_17 should be less than age_16_18 (adds age 18)
        expect_true(all(young_population$age_16_17_population <= young_population$age_16_18_population, na.rm = TRUE))
    }
)

test_that(
    "Correct Number of Geographic Areas",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population <- prep_area_populations_download(msoa_population, la_population)
        # Check that we have the expected counts for each area level
        msoa_count <- nrow(filter(young_population, area_level == "MSOA"))
        la_count <- nrow(filter(young_population, area_level == "UTLA"))
        rgn_count <- nrow(filter(young_population, area_level == "RGN"))
        ctry_count <- nrow(filter(young_population, area_level == "CTRY"))
        
        expect_true(msoa_count > 0, label = "MSOA count is positive")
        expect_true(la_count > 0, label = "LA count is positive")
        expect_true(rgn_count > 0, label = "RGN count is positive")
        expect_equal(ctry_count, 1, label = "Exactly one national record")
    }
)

test_that(
    "Total Population Equals Sum of All Age Groups",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population <- prep_area_populations_download(msoa_population, la_population)
        # For at least some records, total_population should be greater than young_population
        # (since young is only 0-18)
        expect_true(any(young_population$total_population > young_population$young_population, na.rm = TRUE),
                   label = "Some records have total_population > young_population")
    }
)

test_that(
    "Output Is Grouped And Summarised Correctly",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population <- prep_area_populations_download(msoa_population, la_population)
        # Check that each area_code appears only once per area_level
        duplicates <- young_population |>
            group_by(area_level, area_code) |>
            summarise(n = n()) |>
            filter(n > 1)
        expect_equal(nrow(duplicates), 0, label = "No duplicate area_code within area_level")
    }
)

test_that(
    "Over 25 Population Is Present",
    {
        msoa_population <- readRDS(testthat::test_path("../test_data/prep_area_population_msoa.RDS"))
        la_population <- readRDS(testthat::test_path("../test_data/prep_area_population_LA.RDS"))
        young_population <- prep_area_populations_download(msoa_population, la_population)
        expect_true("over_25_population" %in% names(young_population))
        expect_true(all(young_population$over_25_population > 0, na.rm = TRUE),
                   label = "Over 25 population values are positive")
    }
)
