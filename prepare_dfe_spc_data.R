#' This code prepares a data file of population data for, LAs and GORs for upload to the Area Insights database.
#' Prepares from the DfE publication on Schools, pupils and their characteristics 
#' 1. EAL
#' 2. FSM
#' 3. Cross border movement (pupil mobility) - currently from last years publication (23/24)
#' Then also updates the data sources table on AI staging with the publication date (line 23/24)
#' and update date (whenever it was ran)

# 1. Load the required libraries.
library(readr)
library(dplyr)
library(stringr)
library(janitor)
library(odbc)
library(dbplyr)


# need to download the files anyway for the supporting files (cbm is still 23/24 publication so using the link)
cbm_data_link <- "https://explore-education-statistics.service.gov.uk/data-catalogue/data-set/56f3447c-3950-4075-9aab-4ddc62977806/csv"

# Update this when theres a new publication
# needs to be in DD month in words then YYYY
publication_date_str <- '05 June 2025'
publication_date_str_cbm <- '06 June 2024' # change this back when it's available in 24/25 publication

# set proxies
Sys.setenv(http_proxy = "http://proxy:8080") 
Sys.setenv(https_proxy = "http://proxy:8080")

# import functions 
base::source("./qa_data_functions.r")

# set this option to prevent scientific notation, e.g. 100000 converts to 1e+05
options("scipen" = 10)

# Must set up and ODBC connection to 'daisy' server.
ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")


# get data sources from staging database
data_sources <-
    tbl(
        ai_staging_db,
        in_schema(sql("dbo"), "_data_sources")
    ) |>
        collect() |>
    mutate(update_date = lubridate::force_tz(update_date, tzone = "Europe/London"))


#### 1. EAL data #####
# Read in the data.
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
# if the record already exists then update the update date and publication date (line 21)
# otherwise create the record
if (any(data_sources$publication_identifier == 'eal_percent')){
  data_sources$update_date[data_sources$publication_identifier == 'eal_percent'] <- as.POSIXct(Sys.time(), tz = "Europe/London")
  data_sources$publication_date[data_sources$publication_identifier == 'eal_percent'] <- as.Date(publication_date_str, format = "%d %B %Y")
} else {
  new_row <- data.frame(
    publication_identifier = "eal_percent", 
    publication_name = "Schools, pupils and their characteristics",
    publisher = "Department for Education, Explore education statistics", 
    publication_url = "https://explore-education-statistics.service.gov.uk/find-statistics/school-pupils-and-their-characteristics/",
    publication_date = as.Date(publication_date_str, format = "%d %B %Y"),
    update_date = as.POSIXct(Sys.time(), tz = "Europe/London"),
    description_of_publication = "Numbers and percentages of pupils whose first language is not English. Total values categorised by school phase.",
    geographies = "National, regional, Local authority"
    )
  data_sources <- data_sources |> 
    add_row(new_row)
}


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
# if the record already exists then update the update date and publication date (line 21)
# otherwise create the record
if (any(data_sources$publication_identifier == 'fsm_percent')) {
  data_sources$update_date[data_sources$publication_identifier == 'fsm_percent'] <- as.POSIXct(Sys.time(), tz = "Europe/London")
  data_sources$publication_date[data_sources$publication_identifier == 'fsm_percent'] <- as.Date(publication_date_str, format = "%d %B %Y")
} else {
  new_row <- data.frame(
    publication_identifier = "fsm_percent", 
    publication_name = "Schools, pupils and their characteristics",
    publisher = "Department for Education, Explore education statistics", 
    publication_url = "https://explore-education-statistics.service.gov.uk/find-statistics/school-pupils-and-their-characteristics/",
    publication_date = as.Date(publication_date_str, format = "%d %B %Y"),
    update_date = as.POSIXct(Sys.time(), tz = "Europe/London"),
    description_of_publication = "Numbers and percentages of pupils eligible for free school meals. Total values categorised by school phase.",
    geographies = "National, regional, Local authority"
    )
  data_sources <- data_sources |> 
    add_row(new_row)
}


#### 3. Cross border movement data #####
cross_border_movement_data <-
    read_csv(cbm_data_link) |>
    prep_cross_border_movement_data()


# quick check correct number of rows
n_la <- 153
n_region <- 8
n_national <- 1
n_count <- (n_la + n_region + n_national)

if (nrow(cross_border_movement_data) != n_count) stop("Number of rows is incorrect.")


# 3. Write the data to a CSV file. This can be uploaded to the database into [dbo].[_population], or checked for QA
write_csv(cross_border_movement_data, file = "output/spc_cross_border_movement.csv")

# 6. Write the table directly to the database
dbWriteTable(ai_staging_db, "_pupil_cross_border_movement", cross_border_movement_data, overwrite = TRUE)


# Update data sources table
# if the record already exists then update the update date and publication date (line 21)
# otherwise create the record
if (any(data_sources$publication_identifier == 'cross_border_movement')) {
  data_sources$update_date[data_sources$publication_identifier == 'cross_border_movement'] <- as.POSIXct(Sys.time(), tz = "Europe/London")
  data_sources$publication_date[data_sources$publication_identifier == 'cross_border_movement'] <- as.Date(publication_date_str_cbm, format = "%d %B %Y")
} else {
  new_row <- data.frame(
    publication_identifier = "cross_border_movement", 
    publication_name = "Schools, pupils and their characteristics",
    publisher = "Department for Education, Explore education statistics", 
    publication_url = "https://explore-education-statistics.service.gov.uk/find-statistics/school-pupils-and-their-characteristics/",
    publication_date = as.Date(publication_date_str_cbm, format = "%d %B %Y"),
    update_date = as.POSIXct(Sys.time(), tz = "Europe/London"),
    description_of_publication = "Numbers and percentages of pupils who live in one local authority area while receiving state-funded education in another. Total values categorised by school phase.",
    geographies = "National, regional, Local authority"
    )
  data_sources <- data_sources |> 
    add_row(new_row)
}


# write to data sources table
dbWriteTable(ai_staging_db, "_data_sources", data_sources, overwrite = TRUE)