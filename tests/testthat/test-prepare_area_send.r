#' Unit test script for prepare_area_send.r script
#' 
library(testthat)

source("qa_data_functions.r")

area_send_data <- readRDS("./tests/test_data/area_send_data.RDS")

# Begin tests

test_that(
    "Test data and format is as expected", 
    {
        prepared_area_send <- prep_area_send_download(area_send_data)
        
        expect_equal(prepared_area_send[1,2, drop = TRUE], "London")
        expect_equal(prepared_area_send[5,2, drop = TRUE], "North West")
        expect_equal(prepared_area_send[43, 10, drop = TRUE], "E09000027")

        expect_equal(class(prepared_area_send$local_area_partnership), "character")
        expect_equal(class(prepared_area_send$publication_date), "Date")
        expect_equal(class(prepared_area_send$outcome_sentence), "character")
        expect_equal(class(prepared_area_send$number_of_areas_for_priority_action), "numeric")
        expect_equal(class(prepared_area_send$la_code), "character")
    }
)


test_that(
    "Columns are in correct format", 
    {

    }
)