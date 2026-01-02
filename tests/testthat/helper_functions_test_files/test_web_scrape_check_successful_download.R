library(testthat)
library(mockery)
library(readr)

test_that("successful download logs success and returns data", {

    # Fake data returned by read_csv()
    fake_data <- data.frame(x = 1:3)

    # Mock read_csv to return fake_data
    mock_read <- mock(fake_data)

    # Stub read_csv inside the function
    stub(web_scrape_check_successful_download, "read_csv", mock_read)

    # Starting log
    data_log <- data.frame(
        data_name = character(),
        date = character(),
        outcome = character()
    )

    # set date
    current_time <- "2026-01-02 11:21:21 GMT"

    # Provide a valid URL
    result <- web_scrape_check_successful_download(
        download_url = "https://example.com/file.csv",
        data_name = "Test dataset",
        data_log = data_log,
        current_time = current_time
    )

    # Check read_csv was called once with correct URL
    expect_called(mock_read, 1)
    expect_args(mock_read, 1, "https://example.com/file.csv")

    # Check returned data
    expect_equal(result$data, fake_data)

    # Check log entry
    expect_equal(nrow(result$data_log), 1)
    expect_equal(result$data_log$outcome, "Successful")
    expect_equal(result$outcome, "S")
})

test_that("failed download logs failure and returns NULL data", {

    # No mocking needed because read_csv should NOT be called
    mock_read <- mock()
    stub(web_scrape_check_successful_download, "read_csv", mock_read)

    data_log <- data.frame(
        data_name = character(),
        date = character(),
        outcome = character()
    )
    
    # set date
    current_time <- "2026-01-02 11:21:21 GMT"
    
    # Provide NULL URL
    result <- web_scrape_check_successful_download(
        download_url = NULL,
        data_name = "Test dataset",
        data_log = data_log,
        current_time = current_time)

    # Ensure read_csv was never called
    expect_called(mock_read, 0)

    # Check returned data is NULL
    expect_null(result$data)

    # Check log entry
    expect_equal(nrow(result$data_log), 1)
    expect_equal(result$data_log$outcome, "Failed")
    expect_equal(result$outcome, "F")
    
    # Provide NA URL
    result <- web_scrape_check_successful_download(
        download_url = NA,
        data_name = "Test dataset",
        data_log = data_log,
        current_time = current_time)

    # Ensure read_csv was never called
    expect_called(mock_read, 0)

    # Check returned data is NULL
    expect_null(result$data)

    # Check log entry
    expect_equal(nrow(result$data_log), 1)
    expect_equal(result$data_log$outcome, "Failed")
    expect_equal(result$outcome, "F")

    # Provide Empty URL
    result <- web_scrape_check_successful_download(
        download_url = c(),
        data_name = "Test dataset",
        data_log = data_log,
        current_time = current_time)

    # Ensure read_csv was never called
    expect_called(mock_read, 0)

    # Check returned data is NULL
    expect_null(result$data)

    # Check log entry
    expect_equal(nrow(result$data_log), 1)
    expect_equal(result$data_log$outcome, "Failed")
    expect_equal(result$outcome, "F")
})
