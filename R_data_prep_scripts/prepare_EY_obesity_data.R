
#' This code prepares the obesity data for the EY tab
#' Data from https://www.gov.uk/government/statistics/national-child-measurement-programme-ncmp-annual-report-academic-year-2024-to-2025-england
#' 
#' NOTE: taking from the postcode of the school (not the child tho this is an 
#' option - Table 3b)
#' 
#' NOTE: Data for City of London have been combined with Hackney and data for 
#' Isles of Scilly have been combined with Cornwall in the data set to ensure the data 
#' are non-disclosive. so manually added these later
#' 
#' Update this when theres a new publication
#' needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '05 November 2025'

# Load the required libraries.
library(readODS)
library(odbc)
library(dbplyr)

source("./helpers/prep_data_functions.R")
source("./helpers/constants.R")

# data path
data_path <- "data/NCMP-2024-2025-academic-year-data-tables_v2.ods"

# Read in
ob_data <-
    read_ods(data_path,
        sheet = "Table_11a",
        skip = 4) |>
        prep_ey_obesity_download()

# Write the data to a CSV file
write_csv(ob_data, file = "output/ey_obesity.csv")

# Write the table directly to the database
dbWriteTable(daisy_area_insights_staging, "_ey_obesity", ob_data, overwrite = TRUE)

# Update data sources table
publication_identifier="obesity"
card_title = "Children's overweight and obesity prevalence"
publication_name="Children's overweight and obesity prevalence" 
publisher="NHS"
publication_url="https://digital.nhs.uk/data-and-information/publications/statistical/national-child-measurement-programme" 
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication='Outcomes from the National Child Measurement Programme (NCMP) in England. It covers children in Reception (aged 4 to 5 years) and Year 6 (aged 10 to 11 years) in mainstream state-maintained schools in England. The report contains analyses of body mass index (BMI) classification rates by age, sex, deprivation and ethnicity, as well as geographic analyses.<br>
We show counts for overweight and obese children combined. For further information, please refer to our <a class="govuk-link" href="__METHODOLOGY_URL__">methodology page</a>.'
geographies="National, regional, local authority (upper tier- and lower tier-)"

data_sources_update(publication_identifier, card_title, publication_name, publisher,
    publication_url, publication_date, update_date, description_of_publication, geographies)
