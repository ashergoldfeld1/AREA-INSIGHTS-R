#' This code prepares data files of young and ey population data for MSOAs,
#' LAs and GORs for upload to the Area Insights Staging database.
#' Then also updates the data sources table on AI staging with
#' the publication date (line 13) and update date (whenever it was ran).
#' 
#' The data sets to be downloaded can be found here:
#' https://www.nomisweb.co.uk/datasets/pestsyoala and
#' https://www.nomisweb.co.uk/datasets/pestoa2021
#' 
#' Follow documentation found in AREA-INSIGHTS for further
#' information on which categories to select.

# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str_msoa <- '25 November 2024'
publication_date_str_la <- '30 July 2025'

# 1. Import functions
source("./helpers/prep_data_functions.R")
source("./helpers/constants.R")

# 2. Read all the data.

msoa_population <-
  read_csv(
    "./data/msoa-population-estimate.csv",
    skip = 6,
    n_max = 7264
  ) 

la_population <-
  read_csv(
    "./data/la-population-estimate.csv",
    skip = 5,
    n_max = 231
  ) 

young_population <- prep_area_populations_download(msoa_population, la_population)

# 3. Write the data to a CSV file. These can be uploaded to the database 
# into staging table, or checked for QA, or go to step 5.
write_csv(young_population, file = "output/young_population.csv")

# 4. Write the tables directly to the database
dbWriteTable(daisy_area_insights_staging, "_area_populations", young_population, overwrite = TRUE)

# Update data sources table
publication_identifier = "area-populations-msoa"
card_title = "Population estimates (middle layer super output area)"
publication_name = "Mid-year population estimates"
publisher = "Office for National Statistics, NOMIS"
publication_url = "https://www.nomisweb.co.uk/datasets/pestoa2021"
publication_date = as.Date(publication_date_str_msoa, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication = "The mid-year (30 June) estimates of population are based on results from the latest census of population, allowing for underestimation. Available at MSOA level broken down by age."
geographies = "Middle layer super output area"

data_sources_update(publication_identifier, card_title, 
    publication_name, publisher, publication_url, publication_date, current_time,
    description_of_publication, geographies)

publication_identifier = "area-populations-la"
card_title = "Population estimates (local authority)"
publication_name = "Mid-year population estimates"
publisher = "Office for National Statistics, NOMIS"
publication_url = "https://www.nomisweb.co.uk/datasets/pestsyoala"
publication_date = as.Date(publication_date_str_la, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication = "The mid-year (30 June) estimates of population are based on results from the latest census of population, allowing for underestimation. Available at local authority level broken down by age."
geographies = "National, regional, local authority"

data_sources_update(publication_identifier, card_title, publication_name,
    publisher, publication_url, publication_date, current_time, 
    description_of_publication, geographies)
