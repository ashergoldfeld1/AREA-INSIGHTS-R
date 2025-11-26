#' Unit test script for prepare_area_send.r script
#' 
library(testthat)

area_send_data <- readRDS("../test_data/area_send_data.RDS")

# Begin tests

test_that(
    "Test data and format is as expected", 
    {
        prepared_area_send <- prep_area_send_download(area_send_data)
        
        # Check specific values in the returned data frame (spot checks) 
        # e.g first row, second column is "London"
        expect_equal(prepared_area_send[1, 2, drop = TRUE], "London")
        expect_equal(prepared_area_send[5, 2, drop = TRUE], "North West")
        expect_equal(prepared_area_send[43, 10, drop = TRUE], "E09000027")

        expect_equal(class(prepared_area_send$local_area_partnership), "character")
        expect_equal(class(prepared_area_send$publication_date), "Date")
        expect_equal(class(prepared_area_send$outcome_sentence), "character")
        expect_equal(class(prepared_area_send$number_of_areas_for_priority_action), "numeric")
        expect_equal(class(prepared_area_send$la_code), "character")
    }
)

test_that(
    "Returned Data correct length", 
    {
        # Create an empty table by filtering on a non-existent Ofsted region
        empty_table <- prep_area_send_download(area_send_data |> filter( `Ofsted region` =="asd"))
        # Prepare the full data
        prepared_area_send <- prep_area_send_download(area_send_data)

        expect_equal(nrow(empty_table), 0)
        expect_equal(nrow(prepared_area_send), 64)
    }
)

test_that(
    "Function Breaks appropriately",
    {
        # Create a random data frame with incorrect columns
        random_df <- data.frame(col1 = c(1:10), col2 = c(2:11), col3 = c(51:60))
        
        expect_error(prep_area_send_download(random_df))
        expect_error(prep_area_send_download(area_send_data[,-"Local area partnership"]))
        expect_error(prep_area_send_download(area_send_data[,-"Ofsted region"]))
        expect_error(prep_area_send_download(area_send_data[,-"Inspection start date"]))
        expect_error(prep_area_send_download(area_send_data[,-"Inspection publication date"]))
        expect_error(prep_area_send_download(area_send_data[,-"Inspection outcome"]))
        expect_error(prep_area_send_download(area_send_data[,-"Priority action plan required?"]))
        expect_error(prep_area_send_download(area_send_data[,-"Number of areas for priority action"]))
    }
)
