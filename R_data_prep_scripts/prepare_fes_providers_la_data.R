#' This code prepares FES providers data from Explore Education Statistics
#' Aggregates provider type counts by Local Authority
#'
#' Data source:
#' [Further Education and Skills statistics](https://explore-education-statistics.service.gov.uk/find-statistics/further-education-and-skills/)
#' The file name should be "fes_u09_underlying_data_aims_achievements_202526_6.csv"
#'
#' Returns a data frame with FES providers data aggregated at LA level with provider type counts

# Update this when there are new publications
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str_fes_providers_la <- '8 April 2026'

# Load packages
library(readr)

# Load functions
source("./helpers/helper_functions.R")
source("./helpers/constants.R")
source("./helpers/prep_data_functions.R")

# 1. Read in the data.
fes_providers_la_data <- read_csv("./data/fes_u09_underlying_data_aims_achievements_202526_6.csv")

# 2. Data cleaning and aggregation.
fes_providers_la <- fes_providers_la_data |>
  prep_fes_providers_la_download()

# 3. Write the table to a CSV.
write_csv(fes_providers_la, file = "output/fes_providers_la.csv")

# 4. Write the table to the database.
dbWriteTable(daisy_area_insights_staging, "_fes_providers_la", fes_providers_la, overwrite = TRUE)

# 5. Adding FES Providers LA to the data_sources table
publication_identifier = "fes-providers-la"
card_title = "FES providers by type and local authority"
publication_name = "Further Education and Skills statistics"
publisher = "Department for Education, Explore education statistics"
publication_url = "https://explore-education-statistics.service.gov.uk/find-statistics/further-education-and-skills/"
publication_date = as.Date(publication_date_str_fes_providers_la, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication = "Data showing the counts of further education and skills providers by provider type aggregated at local authority level."
geographies = "Local authority"

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, publication_date, update_date, description_of_publication, geographies)
