#' This code prepares a data file of population-weighted MSOA IDACI scores for upload to the Area Insights database.

# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '26 September 2019'

# 1. Load the required libraries.
library(readr)
library(dplyr)
library(stringr)
library(readxl)
library(janitor)

base::source("./qa_data_functions.r")

n_lsoa <- 33755
n_msoa <- 6856

# 2. Read the data.
iod_scores <- read_csv("./data/File_7_-_All_IoD2019_Scores__Ranks__Deciles_and_Population_Denominators_3.csv") |>
    select(
        LSOA11CD = `LSOA code (2011)`,
        idaci_score = `Income Deprivation Affecting Children Index (IDACI) Score (rate)`,
        child_population = `Dependent Children aged 0-15: mid 2015 (excluding prisoners)`
    )
if (any(is.na(iod_scores))) stop("The Indices of Deprivation data has NAs: check the source data file.")

lsoa_lookup <- read_csv("./data/LSOA_(2011)_to_LSOA_(2021)_to_Local_Authority_District_(2022)_Exact_Fit_Lookup_for_EW_(V3).csv") |>
    select(
        LSOA11CD, LSOA21CD, CHGIND
    ) |>
    filter(str_detect(LSOA11CD, "^E"))
if (any(is.na(lsoa_lookup))) stop("The LSOA lookup has NAs: check the source data file.")

lsoa_msoa_lookup <- read_csv("./data/Output_Area_to_Lower_layer_Super_Output_Area_to_Middle_layer_Super_Output_Area_to_Local_Authority_District_(December_2021)_Lookup_in_England_and_Wales_v3.csv") |>
    select(
        LSOA21CD, MSOA21CD
    ) |>
    distinct(LSOA21CD, .keep_all = TRUE) |>
    filter(str_detect(LSOA21CD, "^E"))
if (any(is.na(lsoa_msoa_lookup))) stop("The LSOA-MSOA lookup has NAs: check the source data file.")

population <- read_csv("./data/population.csv", skip = 4) |>
    mutate(
        child_population = `Aged 4 years and under` + `Aged 5 to 9 years` + `Aged 10 to 15 years`
    ) |>
    select(
        code = mnemonic,
        child_population
    )
if (any(is.na(population$child_population))) stop("Some LSOA(s) and/or MSOA(s) do not have a population value: check the source data file.")


# 3. Convert the 2011 LSOAs to 2021 LSOAs and calculate the population-weighted average score where LSOAs are split or merged.
idaci_lsoa <-
    full_join(
        iod_scores,
        lsoa_lookup,
        by = "LSOA11CD"
    ) |>
    mutate(weighted_score = idaci_score * child_population) |>
    group_by(LSOA21CD) |>
    summarise(
        idaci_score = sum(weighted_score) / sum(child_population)
    )
if (nrow(idaci_lsoa) != n_lsoa) stop("Number of LSOAs in idaci_lsoa is incorrect: check the joins.")
if (any(is.na(idaci_lsoa$idaci_score))) stop("Some LSOA(s) do not have a population value: check the joins.")


# 4. Join the IDACI LSOA data to the LSOA-to-MSOA lookup.
idaci_lsoa_msoa <-
    left_join(
        idaci_lsoa,
        lsoa_msoa_lookup,
        by = "LSOA21CD"
    )
if (nrow(idaci_lsoa_msoa) != n_lsoa) stop("Number of LSOAs in idaci_lsoa_msoa is incorrect: check the joins.")
if (any(is.na(idaci_lsoa_msoa$idaci_score))) stop("Some LSOA(s) do not have a population value: check the joins.")


# 5. Join the IDACI LSOA-MSOA data to the Census 2021 population data. This will be multistep as we need to join both the LSOA and the MSOA populations.
idaci_lsoa_msoa_pop <-
    left_join(
        idaci_lsoa_msoa,
        population,
        by = c("LSOA21CD" = "code")
    ) |>
    left_join(
        population,
        by = c("MSOA21CD" = "code"),
        suffix = c("", "_msoa")
    )
if (nrow(idaci_lsoa_msoa_pop) != n_lsoa) stop("Number of MSOAs in idaci_msoa is incorrect: check the joins.")
if (any(is.na(idaci_lsoa_msoa_pop$child_population))) stop("Some LSOA(s) do not have a population value: check the joins.")
if (any(is.na(idaci_lsoa_msoa_pop$child_population_msoa))) stop("Some MSOA(s) do not have a population value: check the joins.")


# 6. Calculate the population-weighted IDACI score for 2021 MSOAs.
idaci_msoa <-
    idaci_lsoa_msoa_pop |>
    mutate(weighted_score = idaci_score * child_population) |>
    group_by(MSOA21CD) |>
    summarise(
        idaci_score = round_half_up(sum(weighted_score) / unique(child_population_msoa)*100, 2)
    )
# Automate or change the number of MSOAs.
if (nrow(idaci_msoa) != n_msoa) stop("Number of MSOAs in idaci_msoa is incorrect: check the joins.")
if (any(is.na(idaci_msoa$idaci_score))) stop("Some MSOA(s) do not have an IDACI score: check the joins.")

# 7. Read LA Data

idaci_la_data <-
  read_excel(
    "./data/File_11_-_IoD2019_Local_Authority_District_Summaries__upper-tier__.xlsx",
    sheet = "IDACI"
  ) |>
  mutate(
    code_urn = `Upper Tier Local Authority District code (2019)`,
    idaci_score = round_half_up(`IDACI - Average score` * 100, 2)
  ) |>
  select(
    code_urn,
    idaci_score,
    `IDACI - Proportion  of LSOAs in most deprived 10% nationally`
  )

# 8. Break LA data out to current boundaries

cumberland <- idaci_la_data |>
  dplyr::filter(code_urn == "E10000006")|>
  dplyr::mutate(
    code_urn = "E06000063",
  )

westmorland_and_furness <- idaci_la_data |>
  dplyr::filter(code_urn == "E10000006")|>
  dplyr::mutate(
    code_urn = "E06000064",
  )

north_northamptonshire <- idaci_la_data |>
  dplyr::filter(code_urn == "E10000021") |>
  dplyr::mutate(
    code_urn = "E06000061",
  )

west_northamptonshire <- idaci_la_data |>
  dplyr::filter(code_urn == "E10000021") |>
  dplyr::mutate(
    code_urn = "E06000062",
  )

# Rename columns to match those in the table already.
df_to_write <-
  idaci_msoa |>
  rename(
    code_urn = MSOA21CD,
  )

#Combine rows
idaci_score <-
  dplyr::bind_rows(
    idaci_la_data,
    west_northamptonshire,
    north_northamptonshire,
    westmorland_and_furness,
    cumberland,
    df_to_write
  )

# Write the data out to a CSV file. This can be uploaded to the [area_insights_staging] database into [dbo].[_idaci_score], or go to step 8.
write_csv(idaci_score, file = "output/idaci_score.csv")


# Write the table directly to the database.
library(odbc)
library(dbplyr)

# Must set up an ODBC connection to 'daisy' server.
daisy <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(daisy, "_idaci_score", idaci_score, overwrite = TRUE)

# Update data sources table
publication_identifier="idaci"
card_title = "Children in income-deprived families (IDACI)"
publication_name="English indices of deprivation 2019" 
publisher="Ministry of Housing, Communities & Local Government (2018 to 2021)" 
publication_url="https://www.gov.uk/government/statistics/english-indices-of-deprivation-2019" 
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication="This is also referred to as the 'Income Deprivation Affecting Children Index' (IDACI). This is the percentage of children aged 0 to 15 that are affected by the income subdomain of the Index of Multiple Deprivation." 
geographies="Local authority, middle layer super output area (MSOA)"

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, publication_date, update_date, description_of_publication, geographies)
