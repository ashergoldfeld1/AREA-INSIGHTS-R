#' Preparing outline boundaries for SQL Server database
#' 
#' This script helps in creating a CSV file that can be uploaded to SQL Server.
#' 
#' The data can be found here:
#' https://www.data.gov.uk/dataset/85228aec-fe0e-49bf-9455-df000d61e731/counties-and-unitary-authorities-may-2023-boundaries-uk-bgc
#' Navigate to the 'Data links' section and there will be a 'Show more' button.
#' Click the link to the GeoJSON file which will comkmence download.
#' 
#' The CTYUA ofsted region lookup csv is a handmade table. Not availiable online.
#' 
#' Update this when theres a new publication
#' needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '9 February 2024'

library(dplyr)
library(readr)
library(odbc)
library(dbplyr)

base::source("./qa_data_functions.r")

# Read the data into sf format
boundaries_path <- "./data/Counties_and_Unitary_Authorities_December_2023_Boundaries_UK_BSC_4952317392296043005.geojson" # INSERT PATH TO FILE HERE
boundaries_sf <- read_sf(boundaries_path)
lookup_la <- read_csv("./data/CTYUA_to_ofsted_region_lookup_2024.csv")

csv_table <- prep_la_geometry_download(boundaries_sf, lookup_la)

# Write CSV
write_excel_csv(csv_table, "boundaries.csv")

# Write to database  
daisy <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")
dbWriteTable(daisy, "_localauthority", csv_table, overwrite = TRUE)

# Update data sources table
publication_identifier="geographical-boundaries-and-codes-la"
card_title = "Geographical boundaries and codes (local authority)"
publication_name="Counties and Unitary Authorities (December 2023) Boundaries UK BSC" 
publisher="Office for National Statistics" 
publication_url="https://geoportal.statistics.gov.uk/datasets/ons::counties-and-unitary-authorities-december-2023-boundaries-uk-bsc-2/about" 
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication="Boundaries for the different levels of geography used in this app. Ofsted: explore an area uses the super generalised boundaries that are clipped to the coastline (mean high water mark). We create boundaries for Ofsted regions by joining local authority boundaries." 
geographies="Local authority" 

data_sources_update(publication_identifier, card_title, publication_name, publisher,
    publication_url, publication_date, update_date, description_of_publication, geographies)