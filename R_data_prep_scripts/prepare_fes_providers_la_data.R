#' This code prepares FES providers data from Explore Education Statistics
#' Aggregates provider type counts by Local Authority
#'
#' Data source:
#' [Further education and skills statistics](https://explore-education-statistics.service.gov.uk/find-statistics/further-education-and-skills/)
#' Download the .zip from the DfE statistics service and place inside `data`
#'
#' Returns a data frame with FES providers data aggregated at LA level with provider type counts

# Update this when there are new publications
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str_fes_providers_la <- '26 March 2026'

# 1. Load the required libraries.
source("./helpers/prep_data_functions.R")
source("./helpers/constants.R")

# 2. Read the data.
temp_dir <- extract_nested_zip("./data/further-education-and-skills_2025-26.zip", "fes_u09.*\\.zip$")
fes_providers_la <- read_csv(file.path(temp_dir, "fes_u09_underlying_data_aims_achievements_202526_6.csv")) |> 
  prep_fes_providers_la_download()

# 3. Write the data to a CSV file.
write_csv(fes_providers_la, file = "output/fes_providers_la.csv")

# 4. Write the table directly to the database.
dbWriteTable(daisy_area_insights_staging, "_fes_providers_la", fes_providers_la, overwrite = TRUE)

# 5. Add to data sources card
publication_identifier = "fes-providers-la"
card_title = "Further education and skills providers by type and local authority"
publication_name = "Further education and skills statistics"
publisher = "Department for Education, Explore education statistics"
publication_url = "https://explore-education-statistics.service.gov.uk/find-statistics/further-education-and-skills/"
publication_date = as.Date(publication_date_str_fes_providers_la, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication = "Data showing the counts of further education and skills providers by provider type aggregated to local authority level."
geographies = "Local authority"

data_sources_update(publication_identifier, card_title, publication_name, publisher,
  publication_url, publication_date, update_date, description_of_publication, geographies)
