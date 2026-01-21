#' This code prepares a data file of population data for, LAs and GORs for 
#' upload to the Area Insights database.
#' Prepares from the DfE publication on Schools, pupils and their characteristics 
#' Cross border movement (pupil mobility)
#' Then also updates the data sources table on AI staging with the publication date
#' and update date (whenever it was ran)
#' 
#' Data is available here: 
#' https://explore-education-statistics.service.gov.uk/find-statistics/school-pupils-and-their-characteristics/2024-25

# 1. Load the required libraries.
library(readr)

# 2. Set up the publication date
# Update this when theres a new publication
# needs to be in DD month in words then YYYY
publication_date_str_cbm <- '25 September 2025'

# 3. Import functions 
source("./helpers/prep_data_functions.R")
source("./helpers/constants.R")

# 4. Read in the data, prepare it for upload to the database
#### Cross border movement data #####
cross_border_movement_data <-
  read_csv(unz(
    "./data/school-pupils-and-their-characteristics_2024-25.zip",
    "data/spc_cbm.csv"
  )) |>
    prep_cross_border_movement_data()

# 5. Write the data to a CSV file. This can be uploaded to the database into [dbo].[_population], or checked for QA
write_csv(cross_border_movement_data, file = "output/spc_cross_border_movement.csv")

# 6. Write the table directly to the database
dbWriteTable(daisy_area_insights_staging, "_pupil_cross_border_movement", cross_border_movement_data, overwrite = TRUE)

# 7. Update data sources table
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