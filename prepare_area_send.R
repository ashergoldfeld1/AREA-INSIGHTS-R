#' This code prepares the OS/MI from area send for upload to the Area Insights database.
#' Should eventually be taken from the area send datamart but this information isn't currently on there
#' When there is a new publication the data path (line 22) will need to be updated and the sheet name (line 23)
#' 
#' Also updates the data sources table on AI staging with the publication date (line 10)
#' and update date (whenever it was ran)
#' Line 46 will need updating when the publication date is updated too

# Update this when theres a new publication
# needs to be in %d %B %Y aka DD month in words then YYYY
publication_date_str <- '20 August 2025'


# Load packages
library(readODS)

source("qa_data_functions.r")


# Load data
# download most recent ods file from https://www.gov.uk/government/collections/area-send-statistics
data_path <- "./data/Management_information_area_SEND_-_as_at_31_March_2025.ods"
area_send_data <- read_ods(data_path, sheet = 'All_ASEND_Jan_2023_to_Mar_2025', skip = 4, 
        col_types = cols(
                   `Inspection start date` = col_date(format = "%d/%m/%Y"),
                   `Inspection publication date` = col_date(format = "%d/%m/%Y"))) |>
    prep_area_send_download()


# Write the data to a CSV file
write_csv(area_send_data, file = "output/area_send_data.csv")

# Write the table directly to the database
ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_areasend", area_send_data, overwrite = TRUE)


# update the data sources table
publication_identifier = "area-send-inspections"
card_title = "Area SEND inspection outcomes"
publication_name = "Area SEND inspections and outcomes in England"
publisher = "Ofsted"
publication_url = "https://www.gov.uk/government/collections/area-send-statistics"
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication = "Outcomes of area SEND inspections up to 31 March 2025."
geographies = "Local authority"

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, publication_date, update_date, description_of_publication, geographies)
