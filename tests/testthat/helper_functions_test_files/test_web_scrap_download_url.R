library(testthat)
library(xml2)
library(rvest)
library(mockery)

test_that("web_scrap_download_url extracts the download URL correctly", {

  # Mock HTML page containing the input element
  html <- read_html('
    <html>
      <body>
        <input data-testid="copy-download-url" value="https://example.com/download/file.csv" />
      </body>
    </html>
  ')

  result <- web_scrap_download_url(html)

  expect_equal(result, "https://example.com/download/file.csv")
})

test_that("web_scrap_download_url returns NA when no element is found", {

  html <- read_html('
    <html>
      <body>
        <p>No download here</p>
      </body>
    </html>
  ')

  result <- web_scrap_download_url(html)

  expect_equal(result, NA_character_)
})
