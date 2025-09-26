#' This code prepares a data file of population-weighted MSOA IDACI scores for upload to the Area Insights database.

# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '26 September 2019'

# 1. Load the required libraries.
library(readr)
library(readxl)
library(odbc)
library(dbplyr)

source("qa_data_functions.r")


# 2. Read the data.
iod_scores <- read_csv("./data/File_7_-_All_IoD2019_Scores__Ranks__Deciles_and_Population_Denominators_3.csv")
lsoa_lookup <- read_csv("./data/LSOA_(2011)_to_LSOA_(2021)_to_Local_Authority_District_(2022)_Exact_Fit_Lookup_for_EW_(V3).csv")
lsoa_msoa_lookup <- read_csv("./data/Output_Area_to_Lower_layer_Super_Output_Area_to_Middle_layer_Super_Output_Area_to_Local_Authority_District_(December_2021)_Lookup_in_England_and_Wales_v3.csv") 
population <- read_csv("./data/population.csv", skip = 4) 
idaci_la_data <-
  read_excel(
    "./data/File_11_-_IoD2019_Local_Authority_District_Summaries__upper-tier__.xlsx",
    sheet = "IDACI"
  ) 

# 3. Process the data function in qa_data_functions.R
idaci_score <- prep_idaci_score_download(iod_scores, lsoa_lookup, lsoa_msoa_lookup, population, idaci_la_data)


# 4. Write the data out to a CSV file. This can be uploaded to the [area_insights_staging] database into [dbo].[_idaci_score], or go to step 8.
write_csv(idaci_score, file = "output/idaci_score.csv")


# 5. Write the table directly to the database.
# Must set up an ODBC connection to 'daisy' server.
daisy <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(daisy, "_idaci_score", idaci_score, overwrite = TRUE)

# Update data sources table
publication_identifier="children-in-income-deprived-families-idaci"
card_title = "Children in income-deprived families (IDACI)"
publication_name="English indices of deprivation 2019" 
publisher="Ministry of Housing, Communities & Local Government (2018 to 2021)" 
publication_url="https://www.gov.uk/government/statistics/english-indices-of-deprivation-2019" 
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication='This is also referred to as the "Income Deprivation Affecting Children Index" (IDACI). This is the percentage of children aged 0 to 15 that are affected by the income subdomain of the Index of Multiple Deprivation. <br>To understand how we calculated the values shown please refer to our <a class="govuk-link" href="__METHODOLOGY_URL__">methodology page</a>.'
geographies="Local authority, middle layer super output area"

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, publication_date, update_date, description_of_publication, geographies)
