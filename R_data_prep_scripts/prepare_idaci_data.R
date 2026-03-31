#' This code prepares a data file of population-weighted MSOA IDACI scores for upload to the Area Insights database.
#' It reads in multiple data sources (see our documentation), processes them using a function defined in prep_data_functions.R,
#' and then writes the resulting data frame to both a CSV file and directly to the database
#' 
#' Returns:
#' - A CSV file named "idaci_score.csv" in the "output" directory.
#' - A table named "_idaci_score" in the connected database.

# Update this when there's a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- "30 October 2025"

# Load the required libraries.
library(readr)
library(readxl)
library(odbc)
library(dbplyr)

source("./helpers/constants.R")
source("./helpers/prep_data_functions.R")

# Read the data.
iod_scores <- read_csv("./data/File_7_IoD2025_All_Ranks_Scores_Deciles_Population_Denominators.csv")
lsoa_msoa_lookup <- read_csv("./data/Output_Area_to_Lower_layer_Super_Output_Area_to_Middle_layer_Super_Output_Area_to_Local_Authority_District_(December_2021)_Lookup_in_England_and_Wales_v3.csv")
population <- read_csv("./data/population.csv", skip = 4)
idaci_la_data <-
  read_excel(
    "./data/File_11_-_IoD2025_Local_Authority_District_Summaries__upper-tier_.xlsx",
    sheet = "IDACI"
  )
msoa_la_lookup <- read_csv("./data/Middle_Layer_Super_Output_Area_(2021)_to_Upper_Tier_Local_Authorities_(2023)_Lookup_in_England_and_Wales.csv") |>
    select(MSOA21CD, UTLA23CD, UTLA23NM)

# Join LA codes to msoa lookup
lsoa_msoa_la_lookup <- lsoa_msoa_lookup |>
    left_join(msoa_la_lookup, by = "MSOA21CD")

# Process the data function in prep_data_functions.R
idaci_score <- prep_idaci_score_download(iod_scores, lsoa_msoa_la_lookup, 
    population, idaci_la_data) 

# Write the data out to a CSV file
write_csv(idaci_score, file = "output/idaci_score.csv")

# Write the table directly to the database.
dbWriteTable(daisy_area_insights_staging, "_idaci_score", idaci_score, overwrite = TRUE)

# Update data sources table
publication_identifier <- "children-in-income-deprived-families-idaci"
card_title <- "Children in income-deprived families (IDACI)"
publication_name <- "English indices of deprivation 2025"
publisher <- "Ministry of Housing, Communities & Local Government (2021 to 2025)"
publication_url <- "https://www.gov.uk/government/statistics/english-indices-of-deprivation-2025" 
publication_date <- as.Date(publication_date_str, format = "%d %B %Y")
update_date <- as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication <- 'This is also referred to as the "Income Deprivation Affecting Children Index" (IDACI). 
  This is the percentage of children aged 0 to 15 that are affected by the income subdomain of the Index of Multiple Deprivation. 
  <br>To understand how we calculated the values shown please refer 
  to our <a class="govuk-link" href="__METHODOLOGY_URL__">methodology page</a>.'
geographies <- "Local authority, middle layer super output area"

data_sources_update(
  publication_identifier, 
  card_title, 
  publication_name, 
  publisher, 
  publication_url,
  publication_date, 
  update_date, 
  description_of_publication, 
  geographies
  )