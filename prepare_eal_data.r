# Load packages
library(dplyr)
library(readr)
library(stringr)
library(tidyr)

# set this option to prevent scientific notation, e.g. 100000 converts to 1e+05
options("scipen" = 10)

# Read in the data.
eal_data <- 
    read_csv(unz(
        "./data/school-pupils-and-their-characteristics_2023-24.zip",
        "data/spc_pupils_ethnicity_and_language_.csv"
    )) |>
    filter(
        time_period == 202324,
        phase_type_grouping == "Total",
        ethnicity_minor == "Total",
        language %in% c(
             "Known or believed to be other than English",
             "Total") 
        ) |>
    select(geographic_level, country_code, region_code, new_la_code, language, headcount, percent_of_pupils)

# LA level data
la_eal <- eal_data |>
    filter(
        geographic_level == "Local authority",
        language == "Known or believed to be other than English"
    ) |>
    select(
        code_urn = new_la_code,
        eal_number = headcount,
        eal_percent = percent_of_pupils
    )
if (nrow(la_eal) != 153) stop("Number of local authorities is incorrect: check the data and filters.")
if (any(is.na(la_eal$eal_percent))) stop("Some LA(s) are missing FSM values: check the data.")

# Regional-level data. Replace the codes for the North East and Yorkshire and The Humber regions to 'E12000099'. Then combine these values to get the percentage EAL for the Ofsted region.
region_eal <-
    eal_data |>
    filter(
        geographic_level == "Regional"
    ) |>
    select(code_urn = region_code, language, headcount) |>
    pivot_wider(
        names_from = "language",
        values_from = "headcount"
    ) |>
    mutate(code_urn = case_when(
        code_urn %in% c("E12000003", "E12000001") ~ "E12000099",
        TRUE ~ code_urn
    )) |>  
    group_by(code_urn) |>
    summarise(
        eal_number = sum(`Known or believed to be other than English`),
        eal_percent = round_half_up(sum(`Known or believed to be other than English`) / sum(`Total`) * 100, 5)
    )
if (nrow(region_eal) != 8) stop("Number of regions is incorrect: check the data and filters.")
if (any(is.na(region_eal$eal_number))) stop("Some region(s) are missing FSM values: check the data.")
if (any(is.na(region_eal$eal_percent))) stop("Some region(s) are missing FSM values: check the data.")

# 5. National-level data.
nation_eal <- eal_data |>
    filter(
        geographic_level == "National",
        language == "Known or believed to be other than English"
    ) |>
    select(
        code_urn = country_code,
        eal_number = headcount,
        eal_percent = percent_of_pupils
    )

# Append tables.
eal_table <- bind_rows(
    la_eal,
    region_eal,
    nation_eal
)
write_excel_csv(eal_table, file = "output/eal_table.csv")

# 7. Write the table to the database.
library(odbc)
library(dbplyr)

# Must set up and ODBC connection to 'daisy' server.
ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_eal_percent", eal_table, overwrite = TRUE)

