#' This code prepares the OS/MI from area send for upload to the Area Insights database.
#' Should eventually be taken from the area send datamart but this information isn't currently on there
#' 

# Load packages
library(dplyr)
library(readr)
library(stringr)
library(tidyr)
library(odbc)
library(DBI)
library(janitor)
library(dbplyr)
library(readODS)

source("qa_data_functions.r")


# Load data
# download most recent ods file from https://www.gov.uk/government/collections/area-send-statistics
data_path <- "./data/Area_SEND_inspection_data_01_January_2023_to_31_December_2024.ods"
area_send_data <- read_ods(data_path, sheet = 'All_ASEND_Jan_2023_to_Dec_2024', skip = 4, 
        col_types = cols(
                   `Inspection start date` = col_date(format = "%d/%m/%Y"),
                   `Inspection publication date` = col_date(format = "%d/%m/%Y"))) |>
    prep_area_send_download()


# Write the data to a CSV file
write_csv(area_send_data, file = "output/area_send_data.csv")

# Write the table directly to the database
ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_db, "_areasend", area_send_data, overwrite = TRUE)