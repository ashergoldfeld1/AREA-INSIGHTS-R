library(testthat)

source("qa_data_functions.r")

test_list <- readRDS("./tests/testthat/test_list.rds")

test_that(
    "Check values are in correct space", 
    {
        expect_equal(
            prep_idaci_score_download(test_list$iod_scores, test_list$lsoa_msoa_lookup, 
                test_list$population, test_list$idaci_la_data)[1,2, drop = TRUE], 49.4
        )
        expect_equal(
            prep_idaci_score_download(test_list$iod_scores, test_list$lsoa_msoa_lookup, 
            test_list$population, test_list$idaci_la_data)[18,2, drop = TRUE], 55.4
        )
        expect_equal(
            prep_idaci_score_download(test_list$iod_scores, test_list$lsoa_msoa_lookup, 
            test_list$population, test_list$idaci_la_data)[18,4, drop = TRUE], "LA"
        )
    }
)

test_that(
    "Ranks sum to correct value",
    {
        expect_equal(
            sum(prep_idaci_score_download(test_list$iod_scores, test_list$lsoa_msoa_lookup, 
            test_list$population, test_list$idaci_la_data) |> 
            filter(geography_level == "MSOA") |>
            select(rank_national_interger)), 6856*(6856+1)/2)
    }
)

test_that(
    "No returned NAs", 
    {
        expect_equal(mean(is.na(prep_idaci_score_download(test_list$iod_scores, test_list$lsoa_msoa_lookup, 
            test_list$population, test_list$idaci_la_data) |> 
            filter(geography_level == "MSOA"))),0)
    }
)


test_that(
    "NA's in data frames result in error", 
    {
        # Prepare data frames of NULL values of tests
        iod_score_NA <- test_list$iod_scores |>
            mutate(`LSOA code (2021)` = NA)
        lsoa_msoa_lookup_NA <- test_list$lsoa_msoa_lookup |>
            mutate(LSOA21CD = NA)
        population_NA <- test_list$population |>
            mutate(mnemonic = NA) 
        idaci_la_data_NA <- test_list$idaci_la_data |>
            mutate(`Upper Tier Local Authority District code (2024)` = NA)

        expect_error(prep_idaci_score_download(iod_score_NA, test_list$lsoa_msoa_lookup, 
            test_list$population, test_list$idaci_la_data))
        expect_error(prep_idaci_score_download(test_list$iod_scores, lsoa_msoa_lookup_NA, 
            test_list$population, test_list$idaci_la_data))
        expect_error(prep_idaci_score_download(test_list$iod_scores, test_list$lsoa_msoa_lookup, 
            population_NA, test_list$idaci_la_data))
        expect_error(prep_idaci_score_download(test_list$iod_scores, test_list$lsoa_msoa_lookup, 
            test_list$population, idaci_la_data_NA))    
    }
)


test_that(
    "Pass incorrect number of LSOA's",
    {
        expect_error(prep_idaci_score_download(test_list$iod_scores[-c(1:10),], test_list$lsoa_msoa_lookup, 
            test_list$population, test_list$idaci_la_data))
        expect_error(prep_idaci_score_download(test_list$iod_scores, test_list$lsoa_msoa_lookup[-c(1:20),], 
            test_list$population, test_list$idaci_la_data))
    }
)

test_that(
    "Returns a data Frame", 
    {
        expect_equal(class(prep_idaci_score_download(test_list$iod_scores, test_list$lsoa_msoa_lookup, 
            test_list$population, test_list$idaci_la_data)), c( "tbl_df", "tbl", "data.frame"))
    }
)



