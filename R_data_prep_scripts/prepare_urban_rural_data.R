

#' This code prepares a data file of rural urban classification data for upload to the
#' Area Insights database. Prepares from the ONS publication on rural urban classification in England
#' Currently just processes MSOA but there is also a LA table in the same publication which could be added to the database if needed.
#' 
#' https://www.ons.gov.uk/methodology/geography/geographicalproducts/ruralurbanclassifications/2021ruralurbanclassification
#' 
#' Or directly to the data here:
#' https://www.ons.gov.uk/file?uri=/methodology/geography/geographicalproducts/ruralurbanclassifications/2021ruralurbanclassification/260331rucallsupplementarytables.xlsx
#' 


# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '05 March 2025'

# import functions 
source("./helpers/prep_data_functions.R")
source("./helpers/constants.R")

library(readxl)

# Read the data.
rural_urban_data <-
    read_excel(
        "./data/260331rucallsupplementarytables.xlsx",
        sheet = 6,
        skip = 2
    ) |>
    prep_ruc_download()


# Write the data to a CSV file
write_csv(rural_urban_data, file = "output/rural_urban.csv")

# Write to db
dbWriteTable(daisy_area_insights_staging, "_rural_urban", rural_urban_data, overwrite = TRUE)



# Update data sources table
publication_identifier = "rural-urban-classification"
card_title = "Rural-Urban Classification"
publication_name = "Rural-Urban Classification in England"
publisher = "Office for National Statistics" 
publication_url = "https://www.ons.gov.uk/methodology/geography/geographicalproducts/ruralurbanclassifications/2021ruralurbanclassification"
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication = 'Rural-Urban Classification data for England. The Rural-Urban Classification is a geodemographic classification that categorises areas based on their rural or urban characteristics. It provides insights into the distribution of population and settlements across England.'
geographies = "Middle layer super output areas (MSOAs)"

data_sources_update(publication_identifier, card_title, publication_name, publisher, 
    publication_url, publication_date, update_date, description_of_publication, geographies)
