#' This code prepares a data file of population data for LAs and GORs for upload to the Area Insights database.

# 1. Load the required libraries.
library(readr)
library(dplyr)
library(stringr)

# 2. Read the data.
lookedafter_la <-
  read_csv(
    "./data/looked_after.csv",
  ) |>
  filter(
    time_period == 2024,
    geographic_level == "Local authority",
    population_count == "Children looked after at 31 March each year",
  ) |>
  select(
    code_urn = new_la_code, rate_per_10000
  )

lookedafter_regional <- 
  read_csv(
    "./data/looked_after.csv",
  ) |>
  filter(
    time_period == 2024,
    geographic_level == 'Regional',
    population_count == "Children looked after at 31 March each year",
  ) |>
  select(
    code_urn = region_code, rate_per_10000
  )

lookedafter_national <-
  read_csv(
    "./data/looked_after.csv",
  ) |>
  filter(
    time_period == 2024,
    geographic_level == 'National',
    population_count == "Children looked after at 31 March each year"
  ) |>
  select(
    code_urn = country_code, rate_per_10000
  )


lookedafter_table <- bind_rows(
  lookedafter_la,
  lookedafter_regional,
  lookedafter_national,
)

# 5. Write the data to a CSV file. This can be uploaded to the database into [dbo].[_population], or checked for QA, or go to step 5.
write_csv(sen_table, file = "output/looked_after.csv")

# 6. Write the table directly to the database
library(odbc)
library(dbplyr)

ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights")

dbWriteTable(ai_db, "_lookedafter_percent", lookedafter_table, overwrite = TRUE)
