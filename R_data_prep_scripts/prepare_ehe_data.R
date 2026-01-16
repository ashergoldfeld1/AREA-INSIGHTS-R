#' This code prepares a data file of Electively Home Educated children (EHE) for
#' upload to the Area Insights database. The required data to run this script can
#' be found here:
#' https://explore-education-statistics.service.gov.uk/find-statistics/elective-home-education/

#' Download the .zip from the DfE statistics service and place inside `data`
#' folder in AREA_INSIGHTS-R

# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '12 December 2024'

# 1. Load the required libraries.
library(readr)
library(odbc)

source("./helpers/prep_data_functions.R")
source("./helpers/constants.R")

# 2. Read the data.
ehe_data <- read_csv(unz(
    "./data/elective-home-education_2024-25-autumn-term.zip",
    "data/ehe_census.csv"
  )) |> prep_ehe_data_download()


# 3. Write the data to a CSV file.
write_csv(ehe_data, file = "output/ehe_data.csv")

# 4. Write the table directly to the database
dbWriteTable(daisy_area_insights_staging, "_ehe", ehe_data, overwrite = TRUE)


# Add to data sources card
publication_identifier="elective-home-education"
card_title = "Elective home education (EHE)" 
publication_name="Elective home education" 
publisher="Department for Education, Explore education statistics" 
publication_url="https://explore-education-statistics.service.gov.uk/find-statistics/elective-home-education/" 
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication="This data release consists of counts of children in elective home education (EHE) in England, reported by each local authority. EHE is a term used to describe a choice made by parents to provide education for their children at home instead of sending them to school full-time." 
geographies="National, regional, local authority" 

data_sources_update(publication_identifier, card_title, publication_name, publisher, 
    publication_url, publication_date, update_date, description_of_publication, geographies)