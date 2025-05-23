#' This code prepares a data file of population data for, LAs and GORs for upload to the Area Insights database.

# 1. Load the required libraries.
library(readr)
library(dplyr)
library(stringr)


# 2. Read the data.
sen_data <-
    read_csv(unz(
        "./data/special-educational-needs-in-england_2023-24.zip",
        "data/sen_phase_type_new.csv"
    )) |>
    filter(
        time_period == 202324,
        phase_type_grouping == "Total",
        type_of_establishment == "Total",
        hospital_school == "Total"
    ) |>
    mutate(
      code_urn = case_when(
        geographic_level == "Local authority" ~ new_la_code,
        geographic_level == "Regional" ~ region_code,
        geographic_level == "National" ~ country_code,
        region_code %in% c("E12000003", "E12000001") ~ "E12000099",
      ),
      across(
        c("total_pupils", "sen_support", "ehc_plan", "sen_support_percent", "ehc_plan_percent"),
        \(x) {
          as.integer(case_when(
            x %in% c("x", "z") ~ NA,
            TRUE ~ x
          ))
        }
      )
    ) |>
    group_by(code_urn) |>
    summarise(
      sen_support_number = sum(sen_support, ehc_plan),
      sen_support_percent = round_half_up(sum(sen_support, ehc_plan) / sum(total_pupils) * 100, 5),
      ehc_plan_number = sum(ehc_plan),
      ehc_plan_percent = round_half_up(sum(ehc_plan) / sum(total_pupils) * 100, 5),
    ) |>
    select(
      code_urn,
      sen_support_number,
      sen_support_percent,
      ehc_plan_number,
      ehc_plan_percent
    ) |>
    filter(!code_urn %in% c("E12000003", "E12000001"))


# 3. Write the data to a CSV file. This can be uploaded to the database into [dbo].[_sen_percent], or checked for QA, or go to step 5.
write_csv(sen_data, file = "output/sen_percent.csv")

# 6. Write the table directly to the database
library(odbc)
library(dbplyr)

ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_sen_percent", sen_data, overwrite = TRUE)
