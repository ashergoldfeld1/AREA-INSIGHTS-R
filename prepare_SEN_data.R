#' This code prepares a data file of population data for MSOAs, LAs and GORs for upload to the Area Insights database.

# 1. Load the required libraries.
library(readr)
library(dplyr)
library(stringr)

n_msoa <- 6856
n_la <- 153
n_region <- 9

# 2. Read the data.
sen_la <-
    read_csv(
        "./data/sen_phase_type_new.csv",
    ) |>
    filter(
        time_period == 202324,
        geographic_level == 'Local authority',
        phase_type_grouping == "Total",
        type_of_establishment == "Total",
        hospital_school == "Total",
    ) |>
    select(
        code_urn = new_la_code, sen_support_percent, ehc_plan_percent
    )

sen_regional <- 
  read_csv(
    "./data/sen_phase_type_new.csv",
  ) |>
  filter(
    time_period == 202324,
    geographic_level == 'Regional',
    phase_type_grouping == "Total",
    type_of_establishment == "Total",
    hospital_school == "Total",
  ) |>
  select(
    code_urn = region_code, sen_support_percent, ehc_plan_percent
  )

sen_national <-
  read_csv(
    "./data/sen_phase_type_new.csv",
  ) |>
  filter(
    time_period == 202324,
    geographic_level == 'National',
    phase_type_grouping == "Total",
    type_of_establishment == "Total",
    hospital_school == "Total",
  ) |>
  select(
    code_urn = country_code, sen_support_percent, ehc_plan_percent
  )


sen_table <- bind_rows(
  sen_la,
  sen_regional,
  sen_national,
)

# 5. Write the data to a CSV file. This can be uploaded to the database into [dbo].[_population], or checked for QA, or go to step 5.
write_csv(sen_table, file = "output/sen_percent.csv")

# 6. Write the table directly to the database
library(odbc)
library(dbplyr)

ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights")

dbWriteTable(ai_db, "_sen_percent", "output/sen_percent.csv", overwrite = TRUE)
