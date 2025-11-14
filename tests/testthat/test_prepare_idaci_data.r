library(testthat)

source("qa_data_functions.r")

test_list <- readRDS("./tests/testthat/test_list.rds")

test_that("Check values are in correct space", {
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

test_that("Ranking system works",{
    expect_equal(
        sum(prep_idaci_score_download(test_list$iod_scores, test_list$lsoa_msoa_lookup, 
        test_list$population, test_list$idaci_la_data) |> 
        filter(geography_level == "MSOA") |>
        select(rank_national_interger)), 6856*(6856+1)/2)
}
)

test_that("No returned NAs", {
    expect_equal(mean(is.na(prep_idaci_score_download(test_list$iod_scores, test_list$lsoa_msoa_lookup, 
        test_list$population, test_list$idaci_la_data) |> 
        filter(geography_level == "MSOA"))),0)
}
)

test_that("NA catches in input",{
    expect_error(prep_idaci_score_download(NA, test_list$lsoa_msoa_lookup, 
        test_list$population, test_list$idaci_la_data))
}
)


