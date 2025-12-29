#' This code prepares a data file of population data for, LAs and GORs for 
#' upload to the Area Insights database.
#' Prepares from the DfE publication on Schools, pupils and their characteristics 
#' Cross border movement (pupil mobility)
#' Then also updates the data sources table on AI staging with the publication date
#' and update date (whenever it was ran)
#' 
#' Data is avaliable here: 
#' https://explore-education-statistics.service.gov.uk/find-statistics/school-pupils-and-their-characteristics/2024-25

# 1. Load the required libraries.
library(readr)

# 2. Set up the publication date
# Update this when theres a new publication
# needs to be in DD month in words then YYYY
publication_date_str_cbm <- '25 September 2025'

# 3. Import functions 
base::source("./qa_data_functions.r")

# set this option to prevent scientific notation, e.g. 100000 converts to 1e+05
options("scipen" = 10)

# 4. Connect to the Area Insights staging database
# Must set up and ODBC connection to 'daisy' server.
ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

# 5. Read in the data, prepare it for upload to the database
#### Cross border movement data #####
cross_border_movement_data <-
  read_csv(unz(
    "./data/school-pupils-and-their-characteristics_2024-25.zip",
    "data/spc_cbm.csv"
  )) |>
    prep_cross_border_movement_data()

# 6. Write the data to a CSV file. This can be uploaded to the database into [dbo].[_population], or checked for QA
write_csv(cross_border_movement_data, file = "output/spc_cross_border_movement.csv")

# 7. Write the table directly to the database
dbWriteTable(ai_staging_db, "_pupil_cross_border_movement", cross_border_movement_data, overwrite = TRUE)

# 8. Update data sources table
publication_identifier = "cross-border-movement"
card_title = "Cross-border movement"
publication_name = "Schools, pupils and their characteristics"
publisher = "Department for Education, Explore education statistics"
publication_url = "https://explore-education-statistics.service.gov.uk/find-statistics/school-pupils-and-their-characteristics/"
publication_date = as.Date(publication_date_str_cbm, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication = "Numbers and percentages of pupils who live in one local authority area while receiving state-funded education in another. Total values are categorised by school phase."
geographies = "National, regional, local authority"

data_sources_update(publication_identifier, card_title, publication_name, 
    publisher, publication_url, publication_date, update_date, description_of_publication, geographies)