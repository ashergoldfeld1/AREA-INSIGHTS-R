#' Prepare and upload data for free school meals perceantages in local authorities and regions in England using the School Census data.

# 1. Load packages
library(dplyr)
library(readr)
library(stringr)
library(tidyr)
library(janitor)

# 2. Read in the data.
fsm_data <- read_csv("./data/spc_pupils_fsm.csv") |>
    filter(
        time_period == 202324,
        phase_type_grouping == "Total",
        fsm %in% c(
            "known to be eligible for free school meals (used for FSM in Performance Tables)",
            "number of pupils (used for FSM in Performance Tables)"
        )
    ) |>
    select(geographic_level, region_code, region_name, new_la_code, fsm, headcount, percent_of_pupils)

# 3. Grab LA-level data
la_fsm <- fsm_data |>
    filter(
        geographic_level == "Local authority",
        str_detect(fsm, "known")
    ) |>
    select(
        area_code = new_la_code,
        fsm_percent = percent_of_pupils
    )
if (nrow(la_fsm) != 153) stop("Number of local authorities is incorrect: check the data and filters.")
if (any(is.na(la_fsm$fsm_percent))) stop("Some LA(s) are missing FSM values: check the data.")

# 4. Get the regional-level data. Replace the codes for the North East and Yorkshire and The Humber regions to 'E12000099'. Then combine these values to get the percentage FSM for the Ofsted region.
region_fsm <- fsm_data |>
    filter(
        geographic_level == "Regional"
    ) |>
    select(area_code = region_code, fsm, headcount) |>
    pivot_wider(
        names_from = "fsm",
        values_from = "headcount"
    ) |>
    mutate(area_code = case_when(
        area_code %in% c("E12000003", "E12000001") ~ "E12000099",
        TRUE ~ area_code
    )) |>
    group_by(area_code) |>
    summarise(
        fsm_percent = round_half_up(sum(`known to be eligible for free school meals (used for FSM in Performance Tables)`) / sum(`number of pupils (used for FSM in Performance Tables)`) * 100, 8)
    )
if (nrow(region_fsm) != 8) stop("Number of regions is incorrect: check the data and filters.")
if (any(is.na(region_fsm$fsm_percent))) stop("Some region(s) are missing FSM values: check the data.")

# 5. Append the two tables.
fsm_table <- bind_rows(
    la_fsm,
    region_fsm
)
if (nrow(fsm_table) != 161) stop("Number of rows in `fsm_table` is wrong: some LA(s) or regions(s) are missing.")
if (any(is.na(fsm_table$fsm_percent))) stop("Some LA(s) and/or regions(s) are missing FSM values: check the data.")

# 6. Write the table to a CSV.
write_excel_csv(fsm_table, file = "fsm_table.csv")

# 7. Write the table to the database.
library(odbc)
library(dbplyr)

# Must set up and ODBC connection to 'daisy' server.
daisy <- dbConnect(odbc::odbc(), "daisy", database = "area_insights")

dbWriteTable(daisy, "_fsm_percent", fsm_table, overwrite = TRUE)
