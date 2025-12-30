#' Preparing outline boundaries for each MSOA and uploads SQL Server database
#' 
#' This script helps in creating a CSV file that can be uploaded to SQL Server.
#' 
#' Data for downlaod can be found here:
#' "https://geoportal.statistics.gov.uk/datasets/ons::middle-layer-super-output-areas-december-2021-boundaries-ew-bsc-v3-2/about"



# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '10 July 2024'

source("./qa_data_functions.r")
source("./helpers/constants.R")
source("./helpers/helper_functions.R")

# Read the data into sf format
bound_file <- "./data/Middle_layer_Super_Output_Areas_December_2021_Boundaries_EW_BSC_V3_-787172806895721193.geojson" # INSERT PATH TO FILE HERE
boundary_data <- read_sf(bound_file)
lookup_msoa <- read_csv("./data/Middle_Layer_Super_Output_Area_(2021)_to_Upper_Tier_Local_Authorities_(2023)_Lookup_in_England_and_Wales.csv")
lookup_la <- read_csv("./data/CTYUA_to_ofsted_region_lookup_2024.csv")

msoa_geometry <- prep_msoa_geometry(boundary_data, lookup_msoa, lookup_la)

# write csv
write_csv(msoa_geometry, "msoa_boundaries.csv")

# Upload to db
dbWriteTable(daisy_area_insights_staging, "_msoa", msoa_geometry, overwrite = TRUE)

# Update data sources table
publication_identifier="geographical-boundaries-and-codes-msoa"
card_title = "Geographical boundaries and codes (middle layer super output areas)"
publication_name="Middle layer Super Output Areas (December 2021) Boundaries EW BSC (V3)" 
publisher="Office for National Statistics" 
publication_url="https://geoportal.statistics.gov.uk/datasets/ons::middle-layer-super-output-areas-december-2021-boundaries-ew-bsc-v3-2/about"  
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication="Boundaries for the different levels of geography used in this app. Ofsted: explore an area uses the super generalised boundaries that are clipped to the coastline (mean high water mark)." 
geographies="MSOA" 

data_sources_update(publication_identifier, card_title, publication_name, publisher, 
    publication_url, publication_date, update_date, description_of_publication, geographies)