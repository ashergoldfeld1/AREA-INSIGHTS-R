# Preparing outline boundaries for SQL Server database

# This script helps in creating a CSV file that can be uploaded to SQL Server.

library(sf)
library(dplyr)
library(readr)
library(readxl)

# 1. Read the data into sf format
bound_file <- "./Middle_layer_Super_Output_Areas_December_2021_Boundaries_EW_BSC_V3_-787172806895721193.geojson" # INSERT PATH TO FILE HERE
dat <- read_sf(bound_file)

# 2. Remove unneeded metadata
filtered_dat <- dat |>
    filter(if_any(ends_with("CD"), ~ grepl("^E", .))) |>
    select(
        any_of(c("MSOA21CD", "MSOA21NM", "CTYUA23CD", "CTYUA23NM")),
        LAT, LONG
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
    select(any_of(c("MSOA21CD", "MSOA21NM", "CTYUA23CD", "CTYUA23NM"))) |>
    write_sf("outfile.geojson", delete_dsn = TRUE)

# 4. Reduce data table
csv_table <-
    filtered_dat |>
    select(
        any_of(c("MSOA21CD", "MSOA21NM", "CTYUA23CD", "CTYUA23NM")),
        centre_lat = LAT,
        centre_lon = LONG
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

daisy <- dbConnect(odbc::odbc(), "daisy", database = "area_insights")

# change the table as needed: _msoa or _localauthority
dbWriteTable(daisy, "_msoa", csv_table, overwrite = TRUE)
