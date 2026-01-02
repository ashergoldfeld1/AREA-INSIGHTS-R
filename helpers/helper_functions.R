#' Script of functions used t interact with databases and websites
#' 
#' TOC:
#' * get_population_data
#' * NA_conversion
#' * web_scrap_new_page
#' * web_scrap_download_url
#' * web_scrape_check_successful_download
#' * web_scrape_publication_date
#' * send_webhook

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
    #'      The vector including NAs and formated as numeric
    #' 

    case_when(
        variable %in% c("z", "x", "c", "k") ~ -999,
        TRUE ~ suppressWarnings(as.numeric(variable))
            )
}