#' Prepare and upload data for free school meals percentages in local authorities and regions in England using the School Census data.

# 1. Load packages
library(readr)
library(dplyr)
use("janitor", "round_half_up")
# DB connection
use("odbc", "odbc")
use("DBI", c("dbConnect", "dbWriteTable"))


base::source("./qa_data_functions.r")

# set this option to prevent scientific notation, e.g. 100000 converts to 1e+05
base::options("scipen" = 10)

# 2. Read in the data.
area_fsm <-
    readr::read_csv(base::unz(
        "./data/school-pupils-and-their-characteristics_2024-25.zip",
        "data/spc_pupils_fsm.csv"
    )) |>
    prep_fsm_area_download()

school_fsm <-
    readr::read_csv(base::unz(
        "./data/school-pupils-and-their-characteristics_2024-25.zip",
        "supporting-files/spc_school_level_underlying_data_2025.csv"
    ))  |>
    prep_fsm_school_download()


# 5. Append the two tables.
fsm_table <- dplyr::bind_rows(
    area_fsm,
    school_fsm
) |>
    # do rounding here for consistency and to apply to all areas
    dplyr::mutate(
        fsm_percent = janitor::round_half_up(fsm_percent, 5)
    )


# 6. Write the table to a CSV.
readr::write_excel_csv(fsm_table, file = "fsm_table.csv")

# 7. Write the table to the database.
# Must set up an ODBC connection to 'daisy' server.
ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_fsm_percent", fsm_table, overwrite = TRUE)
