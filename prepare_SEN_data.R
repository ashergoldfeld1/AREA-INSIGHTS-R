#' This code prepares a data file of population data for MSOAs, LAs and GORs for upload to the Area Insights database.

# 1. Load the required libraries.
library(readr)
library(dplyr)
library(stringr)
library(janitor)

n_msoa <- 6856
n_la <- 153
n_region <- 9

# 2. Read the data.
sen_data <-
    read_csv(
        "./data/sen_phase_type_new.csv",
        col_types = list(
          total_pupils = col_integer(),
          sen_support = col_integer(),
          ehc_plan = col_integer(),
          sen_support_percent = col_number(),
          ehc_plan_percent = col_number()
        )
    ) |>
    filter(
        time_period == 202324,
        phase_type_grouping == "Total",
        type_of_establishment == "Total",
        hospital_school == "Total",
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
      sen_support_percent = round_half_up(sum(sen_support) / sum(total_pupils) * 100, 5),
      ehc_plan_percent = round_half_up(sum(ehc_plan) / sum(total_pupils) * 100, 5),
    ) |>
    select(
      code_urn, sen_support_percent, ehc_plan_percent
    ) |>
    filter(!code_urn %in% c("E12000003", "E12000001"))


# 5. Write the data to a CSV file. This can be uploaded to the database into [dbo].[_population], or checked for QA, or go to step 5.
write_csv(sen_data, file = "output/sen_percent.csv")

# 6. Write the table directly to the database
library(odbc)
library(dbplyr)

ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights")

dbWriteTable(ai_db, "_sen_percent", sen_data, overwrite = TRUE)
