library(testthat)

msoa_population <- readRDS("./tests/testthat/test_data/prep_area_population_msoa")
la_population <- readRDS("./tests/testthat/test_data/prep_area_population_LA")

test_that(
    "Test Functions Works As expected",
    {
        young_population <- prep_area_populations_download(msoa_population, la_population)
        expect_equal(young_population[700, 50, drop = TRUE], 1.96566)
        expect_equal(young_population[1000, 4, drop = TRUE], 155)
        expect_equal(young_population[7000, 17, drop = TRUE], 9273)
        expect_equal(young_population[6541, 59, drop = TRUE], 0.90323)
        expect_equal(young_population[4590, 34, drop = TRUE], 106)

        expect_equal(nrow(young_population), 7018)
        expect_equal(ncol(young_population), 71)

        expect_equal(any(is.na(young_population)), FALSE)
    }
)

test_that(
    "Function Catches NA Errors",
    {
        msoa_population[3,3] <- NA 
        expect_warning(prep_area_populations_download(msoa_population, la_population),
            "Some records have NA values.")
        
        msoa_population[3,3] <- 1000
        la_population[3,3] <- NA
        expect_warning(prep_area_populations_download(msoa_population, la_population),
            "Some records have NA values.")
    }
)
