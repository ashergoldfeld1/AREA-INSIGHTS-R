# Attainment data
# =============================================================================
# This script downloads, cleans, and combines multiple datasets related to
# pupil attainment in England, including:
#   - Phonics Screening Check
#   - Multiplication Tables Check
#   - Key Stage 2 Attainment
#   - Key Stage 4 Performance
#
# Publication dates should be updated each year when new data is released.
# The 'constants.R' file contains database connection details and numeric constants.
# The 'qa_data_functions.r' file contains helper functions to arrange the data.

# Load packages
library(readr)

# Update this when there are new publications
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str_phonics <- '09 October 2025'
publication_date_str_mct <- '20 November 2025'
publication_date_str_ks2 <- '11 December 2025'
publication_date_str_ks4 <- '16 October 2025'

# import functions
source("qa_data_functions.r")
source("helpers/constants.R")


# Phonics
# Download ZIP from https://explore-education-statistics.service.gov.uk/find-statistics/phonics-screening-check-attainment/2024-25
phonics_data <-
    read_csv(unz(
        "data/phonics-screening-check-attainment_2024-25.zip",
        "data/phonics_regional_and_local_authority_2012_to_2025_provisional.csv"
    )) |>
    arrange_phonics_data()
    

# Multiplication tables
# Download ZIP from https://explore-education-statistics.service.gov.uk/find-statistics/multiplication-tables-check-attainment
multiplication_tables <-
    read_csv(unz(
        "data/multiplication-tables-check-attainment_2024-25.zip",
        "data/mtc_regional_la_score_distribution_by_pupil_characteristics_2022_to_2025.csv"
    )) |>
    arrange_multiplication_tables_data()
    

# Key stage 2
# Download ZIP from https://explore-education-statistics.service.gov.uk/find-statistics/key-stage-2-attainment
key_stage_2 <-
    read_csv(unz(
        "data/key-stage-2-attainment_2024-25-revised.zip",
        "data/ks2_regional_local_authority_and_pupil_characteristics_2019_to_2025_revised.csv"
    )) |>
    arrange_key_stage_2_data()


#Key stage 4
#Download ZIP from https://explore-education-statistics.service.gov.uk/find-statistics/key-stage-4-performance
key_stage_4 <-
    read_csv(unz(
    "data/key-stage-4-performance_2024-25.zip",
        "data/202425_all_state_funded_pupils_characteristics_and_geography_breakdowns_provisional.csv"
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
dbWriteTable(daisy_area_insights_staging, "_attainment", joined_table, overwrite = TRUE)

# Adding Phonics
publication_identifier="phonics-attainment" 
card_title = "Phonics screening check attainment" 
publication_name="Phonics screening check attainment" 
publisher="Department for Education, Explore education statistics" 
publication_url="https://explore-education-statistics.service.gov.uk/find-statistics/phonics-screening-check-attainment" 
publication_date=as.Date(publication_date_str_phonics, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication='Attainment of pupils in the 2025 phonics screening check taken at the end of year 1 attending schools in England. <br>To understand how we calculated the values shown please refer to our <a class="govuk-link" href="__METHODOLOGY_URL__">methodology page</a>.' 
geographies="National, regional, local authority" 

data_sources_update(publication_identifier, card_title, publication_name, publisher,
    publication_url, publication_date, update_date, description_of_publication, geographies)

# Adding multiplication attainment
publication_identifier="multiplication-attainment" 
card_title = "Multiplication tables check attainment" 
publication_name="Multiplication tables check attainment" 
publisher="Department for Education, Explore education statistics" 
publication_url="https://explore-education-statistics.service.gov.uk/find-statistics/multiplication-tables-check-attainment" 
publication_date=as.Date(publication_date_str_mct, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication='Multiplication tables check results of pupils at the end of year 4 attending schools in England. <br>To understand how we calculated the values shown please refer to our <a class="govuk-link" href="__METHODOLOGY_URL__">methodology page</a>.' 
geographies="National, regional, local authority" 

data_sources_update(publication_identifier, card_title, publication_name, publisher,
    publication_url, publication_date, update_date, description_of_publication, geographies)

# Adding KS2
publication_identifier="key-stage-2" 
card_title = "Key stage 2 (primary) attainment" 
publication_name="Key stage 2 attainment" 
publisher="Department for Education, Explore education statistics" 
publication_url="https://explore-education-statistics.service.gov.uk/find-statistics/key-stage-2-attainment" 
publication_date=as.Date(publication_date_str_ks2, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication='Revised attainment in assessments taken by pupils in state-funded schools in England at the end of Year 6, when most are age 11. <br>To understand how we calculated the values shown please refer to our <a class="govuk-link" href="__METHODOLOGY_URL__">methodology page</a>.'
geographies="National, regional, local authority" 

data_sources_update(publication_identifier, card_title, publication_name, publisher,
    publication_url, publication_date, update_date, description_of_publication, geographies)

# Adding KS4
publication_identifier="key-stage-4" 
card_title = "Key stage 4 (secondary) performance"
publication_name="Key stage 4 performance" 
publisher="Department for Education, Explore education statistics" 
publication_url="https://explore-education-statistics.service.gov.uk/find-statistics/key-stage-4-performance" 
publication_date=as.Date(publication_date_str_ks4, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication='The GCSE and vocational and technical qualification (VTQ) results of pupils at the end of key stage 4 attending state-funded schools in England. <br>To understand how we calculated the values shown please refer to our <a class="govuk-link" href="__METHODOLOGY_URL__">methodology page</a>.' 
geographies="National, regional, local authority" 

data_sources_update(publication_identifier, card_title, publication_name, publisher,
    publication_url, publication_date, update_date, description_of_publication, geographies)