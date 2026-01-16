#' This code prepares a data file of exclusions and suspensions data for upload to the 
#' Area Insights database. Data comes from the DfE publication
#' 
#' Data can be found here: 
#' https://explore-education-statistics.service.gov.uk/find-statistics/suspensions-and-permanent-exclusions-in-england/2024-25-autumn-term
#' 

# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '20 November 2025'


# Load packages and functions
library(readr)

source("./helpers/prep_data_functions.R")
source("./helpers/constants.R")


# Read Data
exclsus_data <-
  read_csv(unz(
    "data/suspensions-and-permanent-exclusions-in-england_2024-25-autumn-term.zip",
    "data/exc_characteristics.csv"
  )) |>
  prep_exclusions_suspensions_data()

write_csv(exclsus_data, file = "output/exc_sus_total.csv")


# Write the table to the database.
dbWriteTable(daisy_area_insights_staging, "_exclusions_suspensions", exclsus_data, overwrite = TRUE)


# Add to data sources card
publication_identifier="suspensions-and-exclusions"
card_title = "Suspensions and exclusions"
publication_name="Suspensions and permanent exclusions in England" 
publisher="Department for Education, Explore education statistics" 
publication_url="https://explore-education-statistics.service.gov.uk/find-statistics/suspensions-and-permanent-exclusions-in-england/2024-25-autumn-term" 
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication="Numbers and percentages of pupils excluded and suspended by total, free school meals, and SEND student population." 
geographies="National, regional, local authority" 

data_sources_update(publication_identifier, card_title, publication_name, publisher, 
    publication_url, publication_date, update_date, description_of_publication, geographies)