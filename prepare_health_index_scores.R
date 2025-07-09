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

base::source("./qa_data_functions.r")

# 2. Read and clean the raw Health Index data (Sheet 5, skip 2 rows)
health_index <-
  readxl::read_excel(
    "./data/healthindexscoresengland.xlsx",
    sheet = 5,
    skip = 2
  ) |>
  prep_health_index_download()
  

# 6. Write the table to a CSV.
readr::write_excel_csv(health_index, file = "output/health_index.csv")

# 7. Must set up and ODBC connection to 'daisy' server.
daisy <- DBI::dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

DBI::dbWriteTable(daisy, "_health_index", health_index, overwrite = TRUE)
