#' This code prepares data files of young and ey population data for MSOAs, LAs and GORs for upload to the Area Insights Staging database.

# 1. Load the required libraries.
library(readr)
library(dplyr)
library(stringr)

n_msoa <- 6856
n_la <- 153
n_region <- 9

# 2. Read all the data.

msoa_population <- read_csv("./data/msoa-population-estimate.csv", skip = 6, n_max = 7264) |>
  filter(str_detect(mnemonic, "^E")) |>
  mutate(
  `2021 super output area - middle layer` = paste0("msoa2021:", `2021 super output area - middle layer`)
  ) 

# Check NA
if (any(is.na(msoa_population))) warning("Some records have NA values.") 

la_population <- read_csv("./data/la-population-estimate.csv", skip = 6, n_max = 231) |>
  filter(str_detect(mnemonic, "^E")) 

# Check NA
if (any(is.na(la_population))) warning("Some records have NA values.")

# Rename columns to match both datasets
colnames(msoa_population)[colnames(msoa_population) == "2021 super output area - middle layer"] <- "Area"

# Combine the two data frames by rows
population <- rbind(la_population, msoa_population) 

# Create a population download for QA
write_csv(population, file = "output/population.csv")


# 3. Calculate population of ages 18 and under
young_population <- population |>
  mutate(
    area_level = case_when(
      str_detect(Area, "^msoa") ~ "MSOA",
      str_detect(Area, "^lacu") ~ "UTLA",
      str_detect(Area, "^gor") ~ "RGN",
      str_detect(Area, "^country") ~ "CTRY"
    ),
    young_population = rowSums(across(starts_with("Age"), ~ as.numeric(.)))
  ) |>
  select(
    area_level,
    area_code = mnemonic,
    total_population = `All Ages`,
    young_population
  )
if (any(is.na(young_population))) warnings("Some records have NA values.")

# 4. EY population
ey_population <- population |>
  mutate(
    area_level = case_when(
      str_detect(Area, "^msoa") ~ "MSOA",
      str_detect(Area, "^lacu") ~ "UTLA",
      str_detect(Area, "^gor") ~ "RGN",
      str_detect(Area, "^country") ~ "CTRY"
    ),
    ey_population = rowSums(across(c("Age 0", "Age 1", "Age 2", "Age 3", "Age 4"), ~ as.numeric(.))),
  ) |>
  select(
    area_level,
    area_code = mnemonic,
    `Age 0`,
    `Age 1`,
    `Age 2`,
    `Age 3`,
    `Age 4`,
    total_population = `All Ages`,
    ey_population
  )
if (any(is.na(ey_population))) warnings("Some records have NA values.")


# 5. Quick data checks
count_msoa <- nrow(filter(young_population, area_level == "MSOA"))
count_la <- nrow(filter(young_population, area_level == "UTLA"))
count_rgn <- nrow(filter(young_population, area_level == "RGN"))
count_ctry <- nrow(filter(young_population, area_level == "CTRY"))
if (count_msoa != n_msoa) stop("Number of MSOAs is incorrect.")
if (count_la != n_la) stop("Number of LAs is incorrect.")
if (count_rgn != n_region) stop("Number of regions is incorrect.")
if (count_ctry != 1) stop("Number of countries is incorrect.")

# 6. Write the data to a CSV file. These can be uploaded to the database into staging table, or checked for QA, or go to step 5.
write_csv(young_population, file = "output/young_population.csv")

write_csv(ey_population, file = "output/ey_population.csv")

# 7. Write the tables directly to the database
library(odbc)
library(dbplyr)

ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_db, "_area_populations", young_population, overwrite = TRUE)

dbWriteTable(ai_db, "_ey_populations", ey_population, overwrite = TRUE)
