#' This code prepares a data file of population data for, LAs and GORs for upload to the Area Insights database.
#' Prepares from the DfE publication on Schools, pupils and their characteristics 
#' 1. EAL
#' 2. FSM
#' Then also updates the data sources table on AI staging with the publication date (line 14)
#' and update date (whenever it was ran)

# 1. Load the required libraries.
library(readr)


# Update this when theres a new publication
# needs to be in DD month in words then YYYY
publication_date_str <- '05 June 2025'

# import functions 
base::source("./qa_data_functions.r")

# set this option to prevent scientific notation, e.g. 100000 converts to 1e+05
options("scipen" = 10)

# Must set up and ODBC connection to 'daisy' server.
ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")


#### 1. EAL data #####
# Read in the data.
# Download data from https://explore-education-statistics.service.gov.uk/find-statistics/school-pupils-and-their-characteristics/2024-25
eal_data <-
  read_csv(unz(
    "./data/school-pupils-and-their-characteristics_2024-25.zip",
    "data/spc_pupils_ethnicity_and_language.csv"
  )) |>
  # read_csv(eal_data_link) |>
  prep_eal_download()

write_excel_csv(eal_data, file = "output/eal_table.csv")


# Write the table to the database.
dbWriteTable(ai_staging_db, "_eal_percent", eal_data, overwrite = TRUE)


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
  readr::read_csv(base::unz(
    "./data/school-pupils-and-their-characteristics_2024-25.zip",
    "data/spc_pupils_fsm.csv"
  )) |>
  prep_fsm_area_download()

school_fsm <-
  readr::read_csv(base::unz(
    "./data/school-pupils-and-their-characteristics_2024-25.zip",
    "supporting-files/spc_school_level_underlying_data_2025.csv"
  ))  |>
  prep_fsm_school_download()

# 5. Append the two tables.
fsm_table <- dplyr::bind_rows(
  area_fsm,
  school_fsm
) |>
  # do rounding here for consistency and to apply to all areas
  dplyr::mutate(
    fsm_percent = janitor::round_half_up(fsm_percent, 5)
  )


# 6. Write the table to a CSV.
readr::write_excel_csv(fsm_table, file = "fsm_table.csv")

# 7. Write the table to the database.
dbWriteTable(ai_staging_db, "_fsm_percent", fsm_table, overwrite = TRUE)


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