#' This code prepares a data file of population data for, LAs and GORs for upload to the Area Insights database.
#' Prepares from the DfE publication on Schools, pupils and their characteristics 
#' 1. EAL
#' 2. FSM
#' Then also updates the data sources table on AI staging with the publication date (line 14)
#' and update date (whenever it was ran)
#' Download data from https://explore-education-statistics.service.gov.uk/find-statistics/school-pupils-and-their-characteristics/2024-25


# Update this when theres a new publication
# needs to be in DD month in words then YYYY
publication_date_str <- '05 June 2025'

# import functions 
source("./helpers/prep_data_functions.R")
source("./helpers/constants.R")
source("./helpers/helper_functions.R")

#### 1. EAL data #####
# Read in the data.
eal_data <-
  read_csv(unz(
    "./data/school-pupils-and-their-characteristics_2024-25.zip",
    "data/spc_pupils_ethnicity_and_language.csv"
  )) |>
  prep_eal_download()

write_csv(eal_data, file = "output/eal_table.csv")

# Write the table to the database.
dbWriteTable(daisy_area_insights_staging, "_eal_percent", eal_data, overwrite = TRUE)


# Update data sources table
publication_identifier = "pupils-with-english-as-an-additional-language"
card_title = "English as an additional language"
publication_name = "Schools, pupils and their characteristics"
publisher = "Department for Education, Explore education statistics" 
publication_url = "https://explore-education-statistics.service.gov.uk/find-statistics/school-pupils-and-their-characteristics/"
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication = "Numbers and percentages of pupils whose first language is not English. Total values categorised by school phase."
geographies = "National, regional, Local authority"

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, 
  publication_date, update_date, description_of_publication, geographies)


#### 2. FSM data #####
# Read in the data.
area_fsm <-
  read_csv(unz(
    "./data/school-pupils-and-their-characteristics_2024-25.zip",
    "data/spc_pupils_fsm.csv"
  )) |>
  prep_fsm_area_download()

school_fsm <-
  read_csv(unz(
    "./data/school-pupils-and-their-characteristics_2024-25.zip",
    "supporting-files/spc_school_level_underlying_data_2025.csv"
  )) |>
  prep_fsm_school_download()

# Append the two tables.
fsm_table <- bind_rows(
  area_fsm,
  school_fsm
  ) |>
  # do rounding here for consistency and to apply to all areas
  mutate(
    fsm_percent = janitor::round_half_up(fsm_percent, 5)
  ) |>
    mutate(
        across(
            ends_with(c("_pupils", "_percent")),
            \(x) {
                case_when(
                    is.na(x) ~ -999,
                    TRUE ~ x
                )
            }
        )
  )


# Write the table to a CSV.
write_csv(fsm_table, file = "output/fsm_table.csv")

# Write the table to the database.
dbWriteTable(daisy_area_insights_staging, "_fsm_percent", fsm_table, overwrite = TRUE)


# Update data sources table
publication_identifier = "pupils-eligible-for-free-school-meals"
card_title = "Free school meals"
publication_name = "Schools, pupils and their characteristics"
publisher = "Department for Education, Explore education statistics"
publication_url = "https://explore-education-statistics.service.gov.uk/find-statistics/school-pupils-and-their-characteristics/"
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication = "Numbers and percentages of pupils eligible for free school meals. Total values categorised by school phase."
geographies = "National, regional, Local authority"

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, 
  publication_date, update_date, description_of_publication, geographies)