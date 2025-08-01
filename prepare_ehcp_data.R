#' This code prepares a data file of population data for, LAs and GORs for upload to the Area Insights database.
#' Prepares from the DfE publication number of EHC plans by age
#' Outputs:
#'   - table of EHC plans (only EY ages)


# 1. Load the required libraries.
library(readr)
library(dplyr)
library(stringr)
library(janitor)
library(odbc)
library(dbplyr)
library(tidyr)


# import functions 
base::source("./qa_data_functions.r")


########################
### EHC plans by age ###
########################

https://explore-education-statistics.service.gov.uk/find-statistics/education-health-and-care-plans

ehcp_data <-
    read_csv(unz(
        "./data/education-health-and-care-plans_2025.zip",
        "data/caseload.csv"
    )) |>
    prep_ehcp_agegroup_area_download()


# quick check correct number of rows
n_la <- 153
n_region <- 8
n_national <- 1
n_count <- (n_la + n_region + n_national)

if (nrow(ehcp_data) != n_count) stop("Number of rows is incorrect.")

# Write the data to a CSV file
write_csv(ehcp_data, file = "output/ehcp_agegroup_percent.csv")

# Write the table directly to the database
ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")
dbWriteTable(ai_staging_db, "_ehcp_agegroup_percent", ehcp_data, overwrite = TRUE)
