#' This code prepares a data file of population data for LAs and GORs for upload to the Area Insights database.

# 1. Load the required libraries.
library(readr)
library(dplyr)
library(stringr)
library(janitor)

# 2. Read the data.
lookedafter_data <-
  read_csv(
    "./data/looked_after.csv",
    col_types = list(
      population_estimate = col_integer(),
      number = col_integer()
    )
  ) |>
  filter(
    time_period == 2024,
    population_count == "Children looked after at 31 March each year",
  ) |>
  mutate(
    code_urn = case_when(
      geographic_level == "Local authority" ~ new_la_code,
      geographic_level == "Regional" ~ region_code,
      geographic_level == "National" ~ country_code,
    ),
    code_urn = case_when(
      code_urn %in% c("E12000003", "E12000001") ~ "E12000099",
      TRUE ~ code_urn
    )
  ) |>
  group_by(code_urn) |>
  summarise(
    rate_per_10000 = round_half_up(sum(number) / sum(population_estimate) * 10000, 0),
  ) |>
  filter(!code_urn %in% c("E12000003", "E12000001", "E10000006", "E10000021"))

# 5. Write the data to a CSV file. This can be uploaded to the database into [dbo].[_population], or checked for QA, or go to step 5.
write_csv(lookedafter_data, file = "output/looked_after.csv")

# 6. Write the table directly to the database
library(odbc)
library(dbplyr)

ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights")

dbWriteTable(ai_db, "_lookedafter_percent", lookedafter_data, overwrite = TRUE)
