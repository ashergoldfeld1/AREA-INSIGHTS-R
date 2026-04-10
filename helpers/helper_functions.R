#' Script of functions used to interact with databases and websites
#' 
#' TOC:
#' * get_population_data
#' * NA_conversion
#' * combine_yorkshire_NE_regions
#' * web_scrap_new_page
#' * web_scrap_download_url
#' * web_scrape_check_successful_download
#' * web_scrape_publication_date
#' * send_webhook
#' * get_la_codes
#' * get_la_name_ons_codes
#' * extract_nested_zip


# packages
library(dplyr)
library(readr)
library(tidyr)
library(stringr)
library(janitor)
library(DBI)
library(dbplyr)


source("./helpers/constants.R")

get_population_data <- function() {
    #' Retrieve area populations data from the database.
    #' Returns a data frame with area populations.
    #'
    pop <-
    tbl(
        daisy_area_insights_staging,
        I("dbo._area_populations")
    ) |>
    collect()

    return(pop)
}


NA_conversion <- function(variable) {
    #' Converts supressed or missing data from DfE using standard notation and 
    #' returns a vector with NAs (signified by -999)
    #' 
    #' args:
    #'      - variable: (chr) A vector of characters containing data, in chr format
    #' 
    #' returns:
    #'      The vector including NAs and formatted as numeric
    #' 

    case_when(
        variable %in% c("z", "x", "c", "k") ~ -999,
        TRUE ~ suppressWarnings(as.numeric(variable))
        )
}


combine_yorkshire_NE_regions <- function(code_urn) {
    #' Takes a vector of URN's and converts the URN for Yorkshire and the Humber (E12000003)
    #' and the North East (E12000001) to equivalent codes (E12000099) to keep in line with 
    #' Ofsted regional grouping
    #' 
    #' Args:
    #'   - code_urn: A vector of URNs to be searched
    #' 
    #' Return:
    #'   - A vector which has converted any URNs matching E12000003 and E12000001
    #'     to E12000099
    #' 
    #' Example:
    #'   - Let `regions` be a vector of all URN codes for each region in the UK.
    #'     combine_yorkshire_NE_regions(regions), would return a vector of URNs
    #'     with "E12000003" and "E12000001" swapped for "E12000099".

    case_when(
        code_urn %in% c("E12000003", "E12000001") ~ "E12000099",
        TRUE ~ code_urn
    )
}


web_scrap_new_page <- function(page, base_url, file_name) {
#' Scrapes the DfE explore statistics page to get the new pages
#' If it doesnt find a data source it will try the second page
#' Not sure if this would work for anything other than a DfE site
#' 
#' Args:
#'  - page: The publication page parsed using read_html()
#'  - base_url: The base url for the web site
#'  - file_name: The file name for the data file (can be found through the data catalogue)
#' 
#' Returns:
#'     The new parsed page
#' 

  # if the file is data catalogue it searches link text otherwise the span text
  if (file_name == 'Data catalogue') {
    page_url <- page |>
        html_nodes("a") |>
        html_elements(xpath = glue('//a[text()="{file_name}"]')) |>
        html_attr("href")
  } else {
    page_url <- page |>
        html_elements(xpath = glue('//a[span[text()="{file_name}"]]')) |>
        html_attr("href")
  }

# try the second page of results if it isn't found on the first
  if (length(page_url) == 0) {
    print('Trying second page')
    second_page_url <- page |>
        html_nodes("a") |>
        html_elements(xpath = '//a[@aria-label="Page 2"]') |>
        html_attr("href")
        
    # Convert to full URL
    second_page_url <- paste0(base_url, second_page_url)
    # read the new page
    second_page <- read_html(second_page_url)

    # try searching the second page
    page_url <- second_page |>
        html_elements(xpath = glue('//a[span[text()="{file_name}"]]')) |>
        html_attr("href")

  }

  # Convert to full URL
  new_page_url <- paste0(base_url, page_url)
  # read the new page
  new_page <- read_html(new_page_url)
}


web_scrap_download_url <- function(page) {
#' Scrapes the DfE explore statistics page to get the download url for the specific publication
#' Unlikely to work for anything other than a DfE site
#' 
#' Args:
#'  - page: The publication page parsed using read_html()
#' 
#' Returns:
#'     The download url
#' 
  download_url <- page |>
    html_node('input[data-testid="copy-download-url"]') |>
    html_attr("value")
}


web_scrape_check_successful_download <- function(download_url, data_name, data_log, current_time) {
# Checks to see if the url exists - 
# if it doesn't logs a message
# if it does downloads data
#' 
#' Args:
#'  - download_url: The download_url
#'  - data_name: The name of the data for the log (str)
#'  - data_log: The data_log data frame
#'  - current_time: current time when web scrape was undertook
#'     
#' Returns:
#'     The updated data_log data frame
#'      A successfull/failure indicator
#'    

  if (!is.null(download_url) && length(download_url) > 0 && !is.na(download_url))  {
      data <- read_csv(download_url)
      new_row <- data.frame (
          data_name = c(data_name),
          date = current_time,
          outcome = "Successful")
      data_log <- rbind(data_log, new_row)
      outcome <- 'S'
  } else {
    data <- NULL
      new_row <- data.frame (
          data_name = c(data_name),
          date = current_time,
          outcome = "Failed")
      data_log <- rbind(data_log, new_row)
      outcome <- 'F'
  }
    return(list(data = data, data_log = data_log, outcome = outcome))
}


web_scrape_publication_date <- function(page) {
#' Scrapes the DfE explore statistics page to get the pubication date for the specific publication
#' Unlikely to work for anything other than a DfE site
#' 
#' Args:
#'  - page: The publication page parsed using read_html()
#' 
#' Returns:
#'     The published date
#'    
    published_date <- page |>
        html_node('dd.govuk-summary-list__value[data-testid="Published-value"] time') |>
        html_text(trim = TRUE) |>
        lubridate::dmy()
}


send_webhook <- function(teams_webhook_url, error_message) {
    # Send an error message to Area Insights team channel
    message <- list(
      text = "Test",
      attachments = list(
        list(
        contentType = "application/vnd.microsoft.card.adaptive",
        content = list(
          `$schema` = "http://adaptivecards.io/schemas/adaptive-card.json",
          type = "AdaptiveCard",
          version = "1.0",
          body = list(
            list(type = "TextBlock", text = error_message))
          ))))

    # Send the POST request
    response <-  httr2::request(teams_webhook_url) |>
        httr2::req_body_json(message) |>
        httr2::req_headers("Content-Type" = "application/json") |>
        httr2::req_perform()
}


get_la_codes <- function() {
    #' Retrieve LA codes from the database.
    #' 
    #' Args:
    #' 
    #' Returns:
    #'  A data frame of LA codes

    la_code <- tbl(
            daisy_area_insights_staging,
            I("dbo._local_authority_codes_lookup")
        ) |>
        collect() |>
        mutate(
            dfe_code = as.character(dfe_code)
        )
    return(la_code)
}


get_la_name_ons_codes <- function() {
    #' Connects to the staging database and retrieves the LA name and ONS code lookup table.
    #' 
    #' Returns:
    #'  A data.frame with the LA names and ONS codes.
    #' 
    daisy_area_insights_staging <- dbConnect(
        odbc::odbc(),
        "daisy",
        database = "area_insights_staging",
        driver = "ODBC Driver 17 for SQL Server"
    )

    lookup_data <-
        tbl(
            daisy_area_insights_staging,
            in_schema(sql("dbo"), "_common_la_names_ons_codes")
        ) |>
            collect()

    return(lookup_data)
}



extract_nested_zip <- function(zip_file, pattern, temp_dir = tempdir()) {
    #' Extract a nested ZIP file from a parent ZIP
    #'
    #' Args:
    #'   zip_file: (character) path to the parent ZIP file
    #'   pattern: (character) regex pattern to find the nested ZIP file
    #'   temp_dir: (character) temporary directory for extraction
    #'
    #' Returns:
    #'   The path to the extracted CSV file
    
    # Extract parent ZIP
    unzip(zip_file, exdir = temp_dir)
    
    # Find the nested ZIP matching the pattern
    nested_zips <- list.files(file.path(temp_dir, "supporting-files"), 
                              pattern = pattern, 
                              full.names = TRUE)
    
    if (length(nested_zips) == 0 || is.na(nested_zips[1])) {
        stop(paste("No ZIP file found matching pattern:", pattern))
    }
    
    nested_zip <- nested_zips[1]
    
    # Extract nested ZIP
    unzip(nested_zip, exdir = temp_dir)
    
    return(temp_dir)
}
