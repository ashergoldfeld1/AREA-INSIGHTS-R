#' This code prepares a data file of population data for LAs and GORs for upload to the Area Insights database.

# 1. Load the required libraries.
library(readr)
library(dplyr)
library(stringr)

# 2. Read the data.
lookedafter_data <-
  read_csv(unz(
    "./data/children-looked-after-in-england-including-adoptions_2024.zip",
    "data/cla_number_and_rate_per_10k_children.csv"
  )) |>
  filter(
    time_period == 2024,
    population_count == "Children looked after at 31 March each year",
  ) |>
  mutate(
    code_urn = case_when(
      geographic_level == "Local authority" ~ new_la_code,
      region_code %in% c("E12000003", "E12000001") ~ "E12000099",
      geographic_level == "Regional" ~ region_code,
      geographic_level == "National" ~ country_code,
    ),
    population_estimate = as.numeric(case_when(
      population_estimate %in% c("z", "x", "c", "k") ~ NA,
      TRUE ~ population_estimate
    )),
    number = as.numeric(case_when(
      number %in% c("z", "x", "c", "k") ~ NA,
      TRUE ~ number
    ))
  ) |>
  group_by(code_urn) |>
  summarise(
    cla_number = sum(number),
    rate_per_10000 = round_half_up(sum(number) / sum(population_estimate) * 10000, 0),
  ) |>
  filter(!code_urn %in% c("E12000003", "E12000001", "E10000006", "E10000021"))


# 3. Write the data to a CSV file. This can be uploaded to the database into [dbo].[_population], or checked for QA, or go to step 5.
write_csv(lookedafter_data, file = "output/looked_after.csv")

# 6. Write the table directly to the database
library(odbc)
library(dbplyr)

ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_lookedafter_percent", lookedafter_data, overwrite = TRUE)
