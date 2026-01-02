#' Unit tests for web_scrape_new_page function
#' 

library(xml2)
library(rvest)
library(glue)
library(mockery)

test_that("web_scrap_new_page finds link on first page", {

  # Mock HTML for first page
  html_first <- read_html('
    <html>
      <body>
        <a href="/data/file1"><span>My Data File</span></a>
      </body>
    </html>
  ')

  # Mock final page returned by read_html()
  final_page <- read_html("<html><body>OK</body></html>")

  # Create a mock for read_html
  mock_read <- mock(final_page)

  # Stub read_html inside the function
  stub(web_scrap_new_page, "read_html", mock_read)

  result <- web_scrap_new_page(
    page = html_first,
    base_url = "https://example.com",
    file_name = "My Data File"
  )

  # Ensure read_html was called with the correct URL
  expect_called(mock_read, 1)
  expect_args(mock_read, 1, "https://example.com/data/file1")

  expect_s3_class(result, "xml_document")
})

test_that("web_scrap_new_page falls back to second page", {

  # First page has no matching link
  html_first <- read_html('
    <html>
      <body>
        <a aria-label="Page 2" href="/page2"></a>
      </body>
    </html>
  ')

  # Second page contains the link
  html_second <- read_html('
    <html>
      <body>
        <a href="/data/file2"><span>My Data File</span></a>
      </body>
    </html>
  ')

  # Final page returned by read_html()
  final_page <- read_html("<html><body>OK</body></html>")

  # Mock read_html behaviour:
  # 1st call → second page
  # 2nd call → final page
  mock_read <- mock(html_second, final_page)

  stub(web_scrap_new_page, "read_html", mock_read)

  result <- web_scrap_new_page(
    page = html_first,
    base_url = "https://example.com",
    file_name = "My Data File"
  )

  # Check read_html calls
  expect_called(mock_read, 2)

  # First call: load page 2
  expect_args(mock_read, 1, "https://example.com/page2")

  # Second call: load final page
  expect_args(mock_read, 2, "https://example.com/data/file2")

  expect_s3_class(result, "xml_document")
})



