# Import LA and national Health index (children and young people) data into 
# the staging table using the ONS Health Index scores, England data 

# NOTE - Cumbria split into Cumberland and Westmorland and Furness 
# in April 2023, as we are using 2021 health index data we have used Cumbria 
# data for both of these UTLAs

source(".Rprofile")

# 1. Load required packages
library(dplyr)
library(readr)
library(stringr)
library(tidyr)
library(janitor)
library(readxl)

# 2. Read and clean the raw Health Index data (Sheet 5, skip 2 rows)

health_index_data <- read_excel("./data/healthindexscoresengland.xlsx",5, skip=2) |>
  clean_names()|>
  mutate(area_name = ifelse(area_name == "ENGLAND", "England", area_name)
  )|>
  rename(
     area_type         = area_type_note_3,
     health_index_2021 = x2021
  )|>
  select(area_code, area_name, area_type, health_index_2021)

# Check for missing values
if (any(is.na(health_index_data))) stop("The health index data has NAs: check the source data file.")

# 3. Create new LA rows for Cumberland using Cumbria data
Cumberland <- health_index_data |>
  mutate(area_name = ifelse(area_name == "Cumbria", "Cumberland", area_name)
        )|>
  filter(
    area_name == "Cumberland" 
        )|>
select(area_code, area_name, area_type, health_index_2021)

# Check Cumberland data for NAs
if (any(is.na(Cumberland))) stop("The health index data for Cumberland has NAs: check the source data file and check Cumbria.")

# 4. Create new LA rows for Westmorland and Furness using Cumbria data

`Westmorland and Furness` <- health_index_data |> 
  mutate(area_name = ifelse(area_name == "Cumbria", "Westmorland and Furness", area_name)
         )|>
  filter(area_name == "Westmorland and Furness"
         )|>
  select(area_code, area_name, area_type, health_index_2021)

# Check Westmorland and Furness data for NAs
if (any(is.na(`Westmorland and Furness`))) stop("The health index data for Westmorland and Furness has NAs: check the source data file and check Cumbria.")

# 5. Combine all rows into the staging table
health_index <- bind_rows(
  health_index_data,
  Cumberland,
  `Westmorland and Furness`)

# Check if the number of rows is correct
if (nrow(health_index) != (nrow(health_index_data) + nrow(Cumberland) + nrow(`Westmorland and Furness`))) {
  stop("Number of rows in health index is incorrect, check the joins.")
}

# 6. Write the table to a CSV.
write_excel_csv(health_index, file = "health_index.csv")

# 7. Write the table to the database.
library(odbc)
library(dbplyr)

# 8. Must set up and ODBC connection to 'daisy' server.
daisy <- dbConnect(odbc::odbc(), "daisy", database = "area_insights")

dbWriteTable(daisy, "_health_index", health_index, overwrite = TRUE)
