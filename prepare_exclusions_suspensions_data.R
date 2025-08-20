#' This code prepares a data file of exclusions and suspensions data for upload to the Area Insights database.
#' Data comes from the DfE publication
#' 

# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '10 July 2025'

# Load packages
library(readr)

source("qa_data_functions.r")

# Read Data

exclsus_data <-
  read_csv(unz(
    "data/suspensions-and-permanent-exclusions-in-england_2023-24.zip",
    "data/exc_characteristics.csv"
  )) |>
  filter_exclusions_suspensions_data()

write_excel_csv(exclsus_data, file = "output/exc_sus_total.csv")

# Write the table to the database.

ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_exclusions_suspensions", exclsus_data, overwrite = TRUE)


# Add to data sources card
publication_identifier="suspensions-and-exclusions"
card_title = "Suspensions and exclusions"
publication_name="Suspensions and permanent exclusions in England" 
publisher="Department for Education, Explore education statistics" 
publication_url="https://explore-education-statistics.service.gov.uk/find-statistics/suspensions-and-permanent-exclusions-in-england/" 
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication="Numbers and percentages of pupils excluded and suspended by total, free school meals, and SEND student population." 
geographies="National, regional, local authority" 

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, publication_date, update_date, description_of_publication, geographies)