# This code prepares a data file of SEND EY data for LAs and GORs for upload to the Area Insights database.
# Data from 
# https://explore-education-statistics.service.gov.uk/data-catalogue/data-set/3fcd031b-874a-43f2-aab6-2234de4e20a8#dataSetUsage-code-2
# https://explore-education-statistics.service.gov.uk/find-statistics/special-educational-needs-in-england/2023-24


library(readr)
library(dplyr)
library(stringr)
library(janitor)
library(odbc)
library(dbplyr)

# url for the data from GOV.UK 
data_url <- "https://explore-education-statistics.service.gov.uk/data-catalogue/data-set/3fcd031b-874a-43f2-aab6-2234de4e20a8/csv"

# Read the data.
sen_data <-
    read_csv(
        data_url,
        col_types = list(
          pupil_count = col_integer(),
          pupil_percent = col_number()
        )
    ) |>
    filter(
        time_period == 202324,
        phase_type_grouping == "Total",
        pupil_sen_status %in% c("EHC plans","SEN Support"),
        primary_need == "Total",
        breakdown_topic == 'Age',
        breakdown %in% c("Age 2 and under","Age 3", "Age 4", "Age 5")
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
    rename(age_group = breakdown) |>
    group_by(code_urn, age_group) |>
    summarise(across(c(pupil_count, pupil_percent),sum),
            .groups = 'drop') |>
    select(
      code_urn, age_group, pupil_count, pupil_percent
    ) |>
    filter(!code_urn %in% c("E12000003", "E12000001"))


# Write the data to a CSV file
write_csv(sen_data, file = "output/sen_age_ey_percent.csv")

# Write the table directly to the database
ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_db, "_sen_age_ey_percent", sen_data, overwrite = TRUE)