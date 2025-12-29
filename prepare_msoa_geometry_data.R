#' Preparing outline boundaries for each MSOA and uploads SQL Server database
#' 
#' This script helps in creating a CSV file that can be uploaded to SQL Server.
#' 
#' Data for downlaod can be found here:
#' "https://geoportal.statistics.gov.uk/datasets/ons::middle-layer-super-output-areas-december-2021-boundaries-ew-bsc-v3-2/about"



# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '10 July 2024'

library(sf)
library(dplyr)
library(readr)
library(readxl)

base::source("./qa_data_functions.r")

# 1. Read the data into sf format
bound_file <- "./data/Middle_layer_Super_Output_Areas_December_2021_Boundaries_EW_BSC_V3_-787172806895721193.geojson" # INSERT PATH TO FILE HERE
boundary_data <- read_sf(bound_file)
lookup_msoa <- read_csv("./data/Middle_Layer_Super_Output_Area_(2021)_to_Upper_Tier_Local_Authorities_(2023)_Lookup_in_England_and_Wales.csv")
lookup_la <- read_csv("./data/CTYUA_to_ofsted_region_lookup_2024.csv")

# 2. Remove unneeded metadata
filtered_boundary_data <- boundary_data |>
    filter(if_any(ends_with("CD"), ~ grepl("^E", .))) |>
    left_join(select(lookup_msoa, -3, -6, -7)) |>
    left_join(lookup_la, by = c("UTLA23CD" = "CTYUA23CD")) |>
    select(
        MSOA21CD, MSOA21NM,
        LAT, LONG,
        CTYUA23CD = UTLA23CD,
        region, region_code
    ) |>
    # st_set_precision sets the 'rounding' of the coordinates and reduces the
    # amount of numbers (data) sent.
    # '1e4' rounds to 4 decimal places, which equates to about 10 m precision in
    # EPSG 4326.
    st_set_precision(1e4) |>
    st_make_valid()

# 3. Write the file to GeoJSON with reduced precision
# You will need to delete any existing files called "outfile.geojson"
filtered_boundary_data |>
    select(MSOA21CD, MSOA21NM) |>
    write_sf("outfile.geojson", delete_dsn = TRUE)

# 4. Reduce data table
csv_table <-
    filtered_boundary_data |>
    select(
        MSOA21CD, MSOA21NM,
        centre_lat = LAT,
        centre_lon = LONG,
        within_region = region,
        within_region_code = region_code,
        within_la_code = CTYUA23CD
    ) |>
    rename_with(
        \(x) {
            case_when(
                grepl("CD$", x) ~ "region_code",
                grepl("NM$", x) ~ "name",
                TRUE ~ x
            )
        }
    ) |>
    st_drop_geometry()

# 5. Read in GeoJSON lines and join to table
myjson <- readLines("outfile.geojson")

# The range in the GeoJSON starts at the first 'feature' and continues until the last 'feature'.
json_range <- nrow(csv_table) + 5
csv_table$geometry <- gsub(",$", "", myjson[6:json_range])

# 6. Write CSV
write_excel_csv(csv_table, "boundaries.csv")

# 7. Write table directly to the database
library(odbc)
library(dbplyr)

daisy <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

# change the table as needed: _msoa or _localauthority
dbWriteTable(daisy, "_msoa", csv_table, overwrite = TRUE)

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

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, publication_date, update_date, description_of_publication, geographies)