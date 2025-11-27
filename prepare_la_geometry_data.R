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

library(sf)
library(dplyr)
library(readr)
library(stringr)

base::source("./qa_data_functions.r")

# 1. Read the data into sf format
bound_file <- "./data/Counties_and_Unitary_Authorities_December_2023_Boundaries_UK_BSC_4952317392296043005.geojson" # INSERT PATH TO FILE HERE
dat <- read_sf(bound_file)
lookup_la <- read_csv("./data/CTYUA_to_ofsted_region_lookup_2024.csv")

test <- prep_la_geometry_download(dat, lookup_la)
# 2. Remove unneeded metadata
filtered_dat <- dat |>
    filter(if_any(ends_with("CD"), ~ grepl("^E", .))) |>
    left_join(lookup_la) |>
    select(
        CTYUA23CD, CTYUA23NM,
        LAT, LONG,
        region, region_code
    ) |>
    # Replace some LA names to match those used by Ofsted data for joining in SQL
    mutate(
        CTYUA23NM = str_replace_all(
            CTYUA23NM,
            c(
                "^Bournemouth,.+" = "Bournemouth, Christchurch & Poole",
                "^Bristol,.+" = "Bristol",
                ".+Durham$" = "Durham",
                "^Herefordshire,.+" = "Herefordshire",
                "^(Kingston upon Hull),.+" = "\\1",
                "Southend-on-Sea" = "Southend on Sea",
                "St. Helens" = "St Helens"
            )
        )
    ) |>
    # st_set_precision sets the 'rounding' of the coordinates and reduces the
    # amount of numbers (data) sent.
    # '1e4' rounds to 4 decimal places, which equates to about 10 m precision in
    # EPSG 4326.
    st_set_precision(1e4) |>
    st_make_valid()

# 3. Write the file to GeoJSON with reduced precision
# You will need to delete any existing files called "outfile.geojson"
filtered_dat |>
    select(CTYUA23CD, CTYUA23NM) |>
    write_sf("outfile.geojson", delete_dsn = TRUE)

# 4. Reduce data table
csv_table <-
    filtered_dat |>
    select(
       CTYUA23CD, CTYUA23NM,
        centre_lat = LAT,
        centre_lon = LONG,
        within_region = region,
        within_region_code = region_code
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
if (any(is.na(csv_table$within_region))) stop("Some regions aren't matched: check the join.")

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

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, publication_date, update_date, description_of_publication, geographies)