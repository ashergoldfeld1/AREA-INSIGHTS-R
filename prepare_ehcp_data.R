#' This code prepares a data file of population data for, LAs and GORs for upload to the Area Insights database.
#' Prepares from the DfE publication number of EHC plans by age
#' Update the publication date string on line 10
#' Outputs:
#'   - table of EHC plans (only EY ages)


# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '26 June 2025'


# 1. Load the required libraries.
library(readr)
library(odbc)
library(dbplyr)


# import functions 
base::source("./qa_data_functions.r")


########################
### EHC plans by age ###
########################

# download from https://explore-education-statistics.service.gov.uk/find-statistics/education-health-and-care-plans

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


# get data sources from staging database
data_sources <-
    tbl(
        ai_staging_db,
        in_schema(sql("dbo"), "_data_sources")
    ) |>
        collect() |>
    mutate(update_date = lubridate::force_tz(update_date, tzone = "Europe/London"))


# Update data sources table
# if the record already exists then update the update date and publication date (line 21)
# otherwise create the record
if (any(data_sources$publication_identifier == 'ehcp_agegroup')) {
  data_sources$update_date[data_sources$publication_identifier == 'ehcp_agegroup'] <- as.POSIXct(Sys.time(), tz = "Europe/London")
  data_sources$publication_date[data_sources$publication_identifier == 'ehcp_agegroup'] <- as.Date(publication_date_str, format = "%d %B %Y")
} else {
  new_row <- data.frame(

    publication_identifier = "ehcp_agegroup", 
    publication_name = "Education, health and care plans",
    publisher = "Department for Education, Explore education statistics", 
    publication_url = "https://explore-education-statistics.service.gov.uk/find-statistics/education-health-and-care-plans/",
    publication_date = as.Date(publication_date_str, format = "%d %B %Y"),
    update_date = as.POSIXct(Sys.time(), tz = "Europe/London"),
    description_of_publication = "Number of children with an education, health and care plan. Total values categorised by pupil age.",
    geographies = "National, regional, Local authority"
    )
  data_sources <- data_sources |> 
    add_row(new_row)
}
# write to data sources table
dbWriteTable(ai_staging_db, "_data_sources", data_sources, overwrite = TRUE)