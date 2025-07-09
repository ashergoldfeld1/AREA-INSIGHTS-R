# Import LA and national Health index (children and young people) data into 
# the staging table using the ONS Health Index scores, England data 

# NOTE - Cumbria split into Cumberland and Westmorland and Furness 
# in April 2023, as we are using 2021 health index data we have used Cumbria 
# data for both of these UTLAs


# 1. Load required packages
use("dplyr", c("select", "mutate", "filter", "bind_rows", "case_when"))
use("readxl", "read_excel")
use("readr", "write_excel_csv")
use("odbc", "odbc")
use("DBI", c("dbConnect", "dbWriteTable"))

# 2. Read and clean the raw Health Index data (Sheet 5, skip 2 rows)

health_index_data <-
  readxl::read_excel(
    "./data/healthindexscoresengland.xlsx",
    sheet = 5,
    skip = 2
  ) |>
  dplyr::select(
    area_code = `Area Code`,
    area_name = `Area Name`,
    area_type = `Area Type [Note 3]`,
    health_index_2021 = `2021`
  ) |>
  dplyr::mutate(
    area_name = ifelse(area_name == "ENGLAND", "England", area_name)
  ) |>
  dplyr::mutate(area_code = case_when(
    area_code %in% c("E10000023") ~ "E06000065",
    area_code %in% c("E10000027") ~ "E06000066",
    TRUE ~ area_code
  ))

# Check for missing values
if (any(is.na(health_index_data))) stop("The health index data has NAs: check the source data file.")

# 3. Create new LA rows for Cumberland using Cumbria data

cumberland <- health_index_data |>
  dplyr::filter(area_name == "Cumbria")|>
  dplyr::mutate(
    area_code = "E06000063",
    area_name = "Cumberland"
  )

# 4. Create new LA rows for Westmorland and Furness using Cumbria data
westmorland_and_furness <-
  health_index_data |> 
  dplyr::filter(area_name == "Cumbria") |>
  dplyr::mutate(
    area_code = "E06000064",
    area_name = "Westmorland and Furness"
  )

# 5. Combine all rows into the staging table
health_index <-
  dplyr::bind_rows(
    health_index_data,
    cumberland,
    westmorland_and_furness
  )

# need to manually add in city of london and isles of scilly
city_london <- c("E09000001",'City of London','UTLA', -999)
isles_scilly <- c("E06000053",'Isles of Scilly','UTLA', -999)
health_index <- rbind(health_index, city_london, isles_scilly)

# Check if the number of rows is correct
if (nrow(health_index) != (nrow(health_index_data) + nrow(cumberland) + nrow(westmorland_and_furness)+ 2)) {
  stop("Number of rows in health index is incorrect, check the joins.")
}

# 6. Write the table to a CSV.
readr::write_excel_csv(health_index, file = "output/health_index.csv")

# 7. Must set up and ODBC connection to 'daisy' server.
daisy <- DBI::dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

DBI::dbWriteTable(daisy, "_health_index", health_index, overwrite = TRUE)
