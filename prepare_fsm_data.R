#' Prepare and upload data for free school meals perceantages in local authorities and regions in England using the School Census data.

# 1. Load packages
library(dplyr)
library(readr)
library(stringr)
library(tidyr)
library(janitor)

# set this option to prevent scientific notation, e.g. 100000 converts to 1e+05
options("scipen" = 10)

# 2. Read in the data.
fsm_data <-
    read_csv(unz(
        "./data/school-pupils-and-their-characteristics_2023-24.zip",
        "data/spc_pupils_fsm.csv"
    )) |>
    filter(
        time_period == 202324,
        phase_type_grouping == "Total",
        fsm %in% c(
            "known to be eligible for free school meals (used for FSM in Performance Tables)",
            "number of pupils (used for FSM in Performance Tables)"
        )
    ) |>
    select(geographic_level, country_code, country_name, region_code, region_name, new_la_code, fsm, headcount, percent_of_pupils)

school_fsm <-
    read_csv(unz(
        "./data/school-pupils-and-their-characteristics_2023-24.zip",
        "supporting-files/spc_school_level_underlying_data.csv"
    )) |>
    filter(
        time_period == 202324,
    ) |>
        code_urn = as.character(urn),
        # Some schools have values suppressed or not present. These are included as NA.
        fsm_number_pupils = as.numeric(case_when(
            `number of pupils known to be eligible for free school meals (Performance Tables)` == "z" ~ NA,
            TRUE ~ `number of pupils known to be eligible for free school meals (Performance Tables)`
        )),
        fsm_percent = as.numeric(case_when(
            `% of pupils known to be eligible for free school meals (Performance Tables)` == "z" ~ NA,
            TRUE ~ `% of pupils known to be eligible for free school meals (Performance Tables)`
        ))
    )

# 3. Grab LA-level data
la_fsm <- fsm_data |>
    filter(
        geographic_level == "Local authority",
        str_detect(fsm, "known")
    ) |>
    select(
        code_urn = new_la_code,
        fsm_number_pupils = headcount,
        fsm_percent = percent_of_pupils,
    )
if (nrow(la_fsm) != 153) stop("Number of local authorities is incorrect: check the data and filters.")
if (any(is.na(la_fsm$fsm_number_pupils))) stop("Some LA(s) are missing FSM values: check the data.")
if (any(is.na(la_fsm$fsm_percent))) stop("Some LA(s) are missing FSM values: check the data.")

# 4. Get the regional-level data. Replace the codes for the North East and Yorkshire and The Humber regions to 'E12000099'. Then combine these values to get the percentage FSM for the Ofsted region.
region_fsm <- fsm_data |>
    filter(
        geographic_level == "Regional"
    ) |>
    select(code_urn = region_code, fsm, headcount) |>
    pivot_wider(
        names_from = "fsm",
        values_from = "headcount"
    ) |>
    mutate(code_urn = case_when(
        code_urn %in% c("E12000003", "E12000001") ~ "E12000099",
        TRUE ~ code_urn
    )) |>
    group_by(code_urn) |>
    summarise(
        fsm_number_pupils = sum(`known to be eligible for free school meals (used for FSM in Performance Tables)`),
        fsm_percent = round_half_up(sum(`known to be eligible for free school meals (used for FSM in Performance Tables)`) / sum(`number of pupils (used for FSM in Performance Tables)`) * 100, 5)
    )
if (nrow(region_fsm) != 8) stop("Number of regions is incorrect: check the data and filters.")
if (any(is.na(region_fsm$fsm_number_pupils))) stop("Some region(s) are missing FSM values: check the data.")
if (any(is.na(region_fsm$fsm_percent))) stop("Some region(s) are missing FSM values: check the data.")

# 5. Grab the national-level data.
nation_fsm <- fsm_data |>
    filter(
        geographic_level == "National",
        str_detect(fsm, "known")
    ) |>
    select(
        code_urn = country_code,
        fsm_number_pupils = headcount,
        fsm_percent = percent_of_pupils
    )

# 5. Append the two tables.
fsm_table <- bind_rows(
    la_fsm,
    region_fsm,
    nation_fsm,
    school_fsm
)


# 6. Write the table to a CSV.
write_excel_csv(fsm_table, file = "fsm_table.csv")

# 7. Write the table to the database.
library(odbc)
library(dbplyr)

# Must set up and ODBC connection to 'daisy' server.
ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_fsm_percent", fsm_table, overwrite = TRUE)
