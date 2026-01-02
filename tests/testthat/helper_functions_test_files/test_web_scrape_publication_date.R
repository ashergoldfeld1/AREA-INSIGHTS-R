library(testthat)
library(xml2)
library(rvest)
library(lubridate)

test_that("web_scrape_publication_date extracts and parses the date correctly", {

  html <- read_html('
    <html>
      <body>
        <dd class="govuk-summary-list__value" data-testid="Published-value">
          <time>12 January 2024</time>
        </dd>
      </body>
    </html>
  ')

  result <- web_scrape_publication_date(html)

  expect_s3_class(result, "Date")
  expect_equal(result, dmy("12 January 2024"))
})

test_that("web_scrape_publication_date returns NA when date node is missing", {

  html <- read_html('
    <html>
      <body>
        <p>No publication date here</p>
      </body>
    </html>
  ')

  result <- web_scrape_publication_date(html)

  # html_node() returns NULL → html_text() returns character(0) → dmy() returns NA
  expect_true(is.na(result))
})
