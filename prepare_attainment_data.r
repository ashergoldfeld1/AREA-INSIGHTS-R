# Load packages
library(dplyr)
library(readr)
library(stringr)
library(tidyr)
library(odbc)
library(DBI)
library(janitor)

source("qa_data_functions.r")

# Phonics
# Download ZIP from https://explore-education-statistics.service.gov.uk/find-statistics/phonics-screening-check-attainment/2023-24
phonics_data <-
    read_csv(unz(
        "./data/phonics-screening-check-attainment_2023-24.zip",
        "data/phonics_regional_and_local_authority_2012_to_2024_provisional.csv"
    )) |>
    arrange_phonics_data()
    

# Multiplication tables
# Download ZIP from https://explore-education-statistics.service.gov.uk/find-statistics/multiplication-tables-check-attainment/2023-24
multiplication_tables <-
    read_csv(unz(
        "data/multiplication-tables-check-attainment_2023-24.zip",
        "data/regional_and_local_authority_by_pupil_characteristics_2024.csv"
    )) |>
    arrange_multiplication_tables_data()
    

# Key stage 2
# Download ZIP from https://explore-education-statistics.service.gov.uk/find-statistics/key-stage-2-attainment/2023-24
key_stage_2 <-
    read_csv(unz(
        "data/key-stage-2-attainment_2023-24.zip",
        "data/ks2_regional_local_authority_and_pupil_characteristics_2019_to_2024_revised_1.csv"
    )) |>
    arrange_key_stage_2_data()

#Key stage 4
#Download ZIP from https://explore-education-statistics.service.gov.uk/find-statistics/key-stage-4-performance/2023-24
key_stage_4 <-
    read_csv(unz(
    "data/key-stage-4-performance_2023-24.zip",
        "data/202324_la_char_data_revised.csv"
    )) |>
    arrange_key_stage_4_data()   


# Join tables
joined_table <-
    phonics_data |>
    full_join(multiplication_tables) |>
    full_join(key_stage_2) |>
    full_join(key_stage_4) |>
    mutate(
        across(
            c(ends_with("pupils"), ends_with("attainment8")),
            \(x) {
                case_when(
                    is.na(x) ~ -999,
                    TRUE ~ x
                )
            }
        )
    )

# Write the data to a CSV file. These can be uploaded to the database into staging table, or checked for QA, or go to next step.
write_csv(joined_table, file = "output/attainment.csv")

# Write the table directly to the database
ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_attainment", joined_table, overwrite = TRUE)


