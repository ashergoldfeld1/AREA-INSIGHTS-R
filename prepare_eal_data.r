# Load packages
library(dplyr)
library(readr)
library(stringr)
library(tidyr)
library(odbc)
library(DBI)

source("qa_data_functions.r")

# set this option to prevent scientific notation, e.g. 100000 converts to 1e+05
options("scipen" = 10)

# Read in the data.
eal_data <-
    read_csv(unz(
        "./data/school-pupils-and-their-characteristics_2024-25.zip",
        "data/spc_pupils_ethnicity_and_language.csv"
    )) |>
    prep_eal_download()

write_excel_csv(eal_table, file = "output/eal_table.csv")

# 7. Write the table to the database.

# Must set up and ODBC connection to 'daisy' server.
ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_eal_percent", eal_data, overwrite = TRUE)

