#' Import LA, regional, and national Health index (children and young people) data into 
#' the staging table using the ONS Health Index scores, England data. 
#' 
#' Data can be found here:
#' https://www.ons.gov.uk/peoplepopulationandcommunity/healthandsocialcare/healthandwellbeing/datasets/healthindexscoresengland

#' NOTE - Cumbria split into Cumberland and Westmorland and Furness 
#' in April 2023, as we are using 2021 health index data we have set
#' their health index scores to -999 to indicate missing data.
#' City of London and Isles of Scilly also added with -999 scores.

# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '16 June 2023'

# 1. Load required packages
library(readxl)
library(readr)

source("./helpers/constants.R")
source("./helpers/prep_data_functions.R")

# 2. Read and clean the raw Health Index data (Sheet 5, skip 2 rows)
health_index <-
  read_excel(
    "./data/healthindexscoresengland.xlsx",
    sheet = 5,
    skip = 2
  ) |>
  prep_health_index_download()
  

# 3. Write the table to a CSV.
write_csv(health_index, file = "output/health_index.csv")

# 4. Write to 'daisy' server. daisy_area_insights_staging defined in constants.R
dbWriteTable(daisy_area_insights_staging, "_health_index", health_index, overwrite = TRUE)

# Update data sources table
publication_identifier="health-index" 
card_title = "Health Index"
publication_name="Health Index scores, England" 
publisher="Office for National Statistics" 
publication_url="https://www.ons.gov.uk/peoplepopulationandcommunity/healthandsocialcare/healthandwellbeing/datasets/healthindexscoresengland"
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication="Indicates the health of an area measured in three domains: healthy people, healthy lives and healthy places. 
    A score of 100 represents health in England in 2015. A higher number means better health and a lower number means worse health." 
geographies="Local authority" 

data_sources_update(publication_identifier, card_title, publication_name, publisher,
    publication_url, publication_date, update_date, description_of_publication, geographies)