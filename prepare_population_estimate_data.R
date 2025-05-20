#' This code prepares a data file of population data for MSOAs, LAs and GORs for upload to the Area Insights database.

# 1. Load the required libraries.
library(readr)
library(dplyr)
library(stringr)

n_msoa <- 6856
n_la <- 153
n_region <- 9

# 2. Read the data.

msoa_population <- read_csv("./data/msoa-population-estimate.csv", skip = 6, n_max = 7264)
la_population <- read_csv("./data/la-population-estimate.csv", skip = 6, n_max = 231)

# Combine the two data frames by rows
population <- rbind(la_population, msoa_population)


population <-
    read_csv(
        "./data/census-population-data.csv",
        skip = 6,
        n_max = 7452 # exclude tail notes
    ) |>
    filter(str_detect(mnemonic, "^E"))
if (any(is.na(population))) warning("Some records have NA values.")

# 3. Calculate population of ages 18 and under
young_population <- population |>
    mutate(
        area_level = case_when(
            str_detect(Area, "^msoa") ~ "MSOA",
            str_detect(Area, "^lacu") ~ "UTLA",
            str_detect(Area, "^gor") ~ "RGN",
            str_detect(Area, "^country") ~ "CTRY"
        ),
        young_population = rowSums(pick(starts_with("Aged")))
    ) |>
    select(
        area_level,
        area_code = mnemonic,
        total_population = `Total: All usual residents`,
        young_population
    )
if (any(is.na(young_population))) warnings("Some records have NA values.")

# 4. Quick data checks
count_msoa <- nrow(filter(young_population, area_level == "MSOA"))
count_la <- nrow(filter(young_population, area_level == "UTLA"))
count_rgn <- nrow(filter(young_population, area_level == "RGN"))
count_ctry <- nrow(filter(young_population, area_level == "CTRY"))
if (count_msoa != n_msoa) stop("Number of MSOAs is incorrect.")
if (count_la != n_la) stop("Number of LAs is incorrect.")
if (count_rgn != n_region) stop("Number of regions is incorrect.")
if (count_ctry != 1) stop("Number of countries is incorrect.")

# 5. Write the data to a CSV file. This can be uploaded to the database into [dbo].[_population], or checked for QA, or go to step 5.
write_csv(young_population, file = "output/young_population.csv")

# 6. Write the table directly to the database
library(odbc)
library(dbplyr)

ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights")

dbWriteTable(ai_db, "_area_populations", young_population, overwrite = TRUE)
