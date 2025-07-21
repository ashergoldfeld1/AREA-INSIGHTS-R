# Load packages
library(dplyr)
library(readr)
library(stringr)
library(tidyr)
library(odbc)
library(DBI)
library(janitor)

source("qa_data_functions.r")

# Read Data

exclsus_data <-
  read_csv(unz(
    "data/suspensions-and-permanent-exclusions-in-england_2023-24.zip",
    "data/exc_characteristics.csv"
  )) |>
  filter_exclusions_suspensions_data()

write_excel_csv(exclsus_data, file = "output/exc_sus_total.csv")

# Write the table to the database.

ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_exclusions_suspensions", exclsus_data, overwrite = TRUE)

