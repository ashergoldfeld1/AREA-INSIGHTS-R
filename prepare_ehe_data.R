#' This code prepares a data file of Electively Home Educated children (EHE) for upload to the Area Insights database.

# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '12 December 2024'

# 1. Load the required libraries.
library(readr)
library(dplyr)
library(stringr)
library(janitor)
library(stats)
library(odbc)
library(dbplyr)
library(tidyr)

source("qa_data_functions.r")

# 2. Read the data.

ehe_data_total <- read_csv("data/ehe_census.csv") |>
  filter(
    time_period == 202425,
    filter_group == "Total"
  ) |>
  mutate(
    code_urn = case_when(
      geographic_level == "Local authority" ~ new_la_code,
      geographic_level == "Regional" ~ region_code,
      geographic_level == "National" ~ country_code
    ),
    code_urn = case_when(
      code_urn %in% c("E12000003", "E12000001") ~ "E12000099",
      TRUE ~ code_urn
    ),
    rate = as.numeric(ifelse(!grepl("^[0-9.]+$", rate), -999, rate)),
    rate = round_half_up(rate, 2),
    number = as.numeric(ifelse(!grepl("^[0-9.]+$", number), -999, number))
  ) |>
  filter(
    code_urn != "E13000002",
    code_urn != "E13000001"
  ) |>
  select(
    time_period,
    time_identifier,
    code_urn,
    total_ehe_number = number,
    rate
  ) |>
  group_by(time_period, time_identifier, code_urn) |>
  summarise(
    total_ehe_number = sum(total_ehe_number, na.rm=TRUE),
    rate = mean(rate, na.rm = TRUE)
  )

ehe_data_year_group <- read_csv("data/ehe_census.csv") |>
  filter(
    time_period == 202425,
    filter_group == "Year group"
  ) |>
  mutate(
    code_urn = case_when(
      geographic_level == "Local authority" ~ new_la_code,
      geographic_level == "Regional" ~ region_code,
      geographic_level == "National" ~ country_code
    ),
    code_urn = case_when(
      code_urn %in% c("E12000003", "E12000001") ~ "E12000099",
      TRUE ~ code_urn
    ),
    number = as.numeric(ifelse(!grepl("^[0-9.]+$", number,), 0, number)),
    phase = case_when(
      filter %in% c("Reception", "Year 1", "Year 2", "Year 3", "Year 4", "Year 5", "Year 6") ~ "Primary",
      filter %in% c("Year 7", "Year 8", "Year 9", "Year 10", "Year 11") ~ "Secondary",
      TRUE ~ NA_character_,
    )
  ) |>
  select(
    time_period,
    time_identifier,
    code_urn,
    filter, 
    number,
    phase
  ) |>
  filter(
    filter %in% c("Reception", "Year 1", "Year 2", "Year 3", "Year 4", "Year 5", "Year 6", "Year 7", "Year 8", "Year 9", "Year 10", "Year 11")
  ) |>
  group_by(time_period, time_identifier, code_urn, phase) |>
  summarise(
    total_ehe_number = sum(number, na.rm = TRUE)
  )

# 3, Bring in ONS Population Data for percentage calculations

ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights")
ehe_data_year_group <- odbc::dbGetQuery(conn = ai_db, "SELECT [area_code],[primary_population],[secondary_population] FROM [area_insights].[dbo].[API_areapopulations]") |>
  rename(
    code_urn = area_code,
    Primary = primary_population,
    Secondary = secondary_population
  ) |>
  pivot_longer(
    cols = c("Primary", "Secondary"),
    names_to = c("phase"),
    values_to = "number"
  ) |>
  inner_join(
    ehe_data_year_group, population, by=c('phase','code_urn')
  ) |>
  mutate(
    rate = (total_ehe_number / number) * 100,
    rate = round_half_up(rate, 2),
  ) |>
  select(
    time_period,
    time_identifier,
    code_urn,
    phase,
    total_ehe_number,
    rate
  )


ehe_data <- rbind(ehe_data_total, ehe_data_year_group) |>
  mutate(
    phase = ifelse(is.na(phase), "Total", phase)
  ) |>
  group_by(code_urn) |>
  select(
    code_urn,
    phase,
    ehe = total_ehe_number,
    rate
  ) |>
  pivot_wider(
    names_from = "phase",
    values_from = c("ehe", "rate")
  ) |>
  mutate(
    ehe_Total = as.numeric(ifelse(!grepl("^[0-9.]+$", ehe_Total,), -999, ehe_Total)),
    ehe_Primary = as.numeric(ifelse(!grepl("^[0-9.]+$", ehe_Primary,), -999, ehe_Primary)),
    ehe_Secondary = as.numeric(ifelse(!grepl("^[0-9.]+$", ehe_Secondary,), -999, ehe_Secondary)),
    rate_Total = as.numeric(ifelse(!grepl("^[0-9.]+$", rate_Total,), -999, rate_Total)),
    rate_Primary = as.numeric(ifelse(!grepl("^[0-9.]+$", rate_Primary,), -999, rate_Primary)),
    rate_Secondary = as.numeric(ifelse(!grepl("^[0-9.]+$", rate_Secondary,), -999, rate_Secondary)),
  )


# 4. Write the data to a CSV file. This can be uploaded to the database into [dbo].[_population], or checked for QA, or go to step 5.
write_csv(ehe_data, file = "output/ehe_data.csv")

# 5. Write the table directly to the database

ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_ehe", ehe_data, overwrite = TRUE)


# Add to data sources card
publication_identifier="elective-home-education"
card_title = "Elective home education (EHE)" 
publication_name="Elective home education" 
publisher="Department for Education, Explore education statistics" 
publication_url="https://explore-education-statistics.service.gov.uk/find-statistics/elective-home-education/" 
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication="Number and percentage of children electively home educated." 
geographies="National, regional, local authority" 

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, publication_date, update_date, description_of_publication, geographies)