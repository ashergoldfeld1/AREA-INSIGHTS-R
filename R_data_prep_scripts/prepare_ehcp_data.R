#' This code prepares a data file of EHC plans by age from the DfE publication
#' on education, health and care plans.
#' 
#' Download link:
#' https://explore-education-statistics.service.gov.uk/find-statistics/education-health-and-care-plans/
#' 
#' Update the publication date string on line 14 when there is a new publication.
#' Outputs:
#'   - table of EHC plans (only EY ages)


# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '26 June 2025'


# 1. Load the required libraries.
library(readr)


# import functions 
source("./helpers/prep_data_functions.R")
source("./helpers/constants.R")

########################
### EHC plans by age ###
########################

ehcp_data <-
    read_csv(unz(
        "./data/education-health-and-care-plans_2025.zip",
        "data/caseload.csv"
    )) |>
    prep_ehcp_agegroup_area_download()


# Write the data to a CSV file
write_csv(ehcp_data, file = "output/ehcp_agegroup_percent.csv")

# Write the table directly to the database
dbWriteTable(daisy_area_insights_staging, "_ehcp_agegroup_percent", ehcp_data, overwrite = TRUE)


# Update data sources table
publication_identifier = "ehcp"
card_title = "Education, health and care plans"
publication_name = "Education, health and care plans"
publisher = "Department for Education, Explore education statistics"
publication_url = "https://explore-education-statistics.service.gov.uk/find-statistics/education-health-and-care-plans/"
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication = "Number of children with an education, health and care plan. Total values categorised by pupil age."
geographies = "National, regional, local authority"

data_sources_update(publication_identifier, card_title, publication_name, publisher, 
    publication_url, publication_date, update_date, description_of_publication, geographies)
