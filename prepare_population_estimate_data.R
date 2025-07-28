#' This code prepares data files of young and ey population data for MSOAs, LAs and GORs for upload to the Area Insights Staging database.

# 1. Load the required libraries.
library(readr)
library(dplyr)
library(stringr)

n_msoa <- 6856
n_la <- 153
n_region <- 8

# Update this when theres a new publication
# needs to be in DD month in words then YYYY
publication_date_str <- '08 October 2024'

# 2. Read all the data.

msoa_population <-
  read_csv(
    "./data/msoa-population-estimate.csv",
    skip = 6,
    n_max = 7264
  ) |>
  filter(str_detect(mnemonic, "^E")) |>
  mutate(
    `2021 super output area - middle layer` = paste0("msoa2021:", `2021 super output area - middle layer`)
  ) |>
  rename(
    Area = `2021 super output area - middle layer`
  )

# Check NA
if (any(is.na(msoa_population))) warning("Some records have NA values.") 

la_population <-
  read_csv(
    "./data/la-population-estimate.csv",
    skip = 5,
    n_max = 231
  ) |>
  filter(str_detect(mnemonic, "^E")) 
# Check NA
if (any(is.na(la_population))) warning("Some records have NA values.")


# Combine the two data frames by rows
population <- rbind(la_population, msoa_population) 

# 3. Calculate population of ages 18 and under
young_population <-
  population |>
  mutate(
    area_level = case_when(
      str_detect(Area, "^msoa") ~ "MSOA",
      str_detect(Area, "^lacu") ~ "UTLA",
      str_detect(Area, "^gor") ~ "RGN",
      str_detect(Area, "^country") ~ "CTRY"
    ),
    ey_population = rowSums(across(c("Age 0", "Age 1", "Age 2", "Age 3", "Age 4", "Age 5"), ~ as.integer(.))),
    young_population = rowSums(across(starts_with("Age"), ~ as.integer(.))),
    primary_population = rowSums(across(c("Age 5", "Age 6", "Age 7", "Age 8", "Age 9", "Age 10", "Age 11"), ~ as.integer(.))), # summing 5-11
    secondary_population = rowSums(across(c("Age 12", "Age 13", "Age 14", "Age 15", "Age 16"), ~ as.integer(.))), # summing 12-16
    mnemonic = case_when(
      mnemonic %in% c("E12000001", "E12000003") ~ "E12000099",
      TRUE ~ mnemonic
    ),
    `All Ages` = as.integer(`All Ages`),
    across(starts_with("Age "), as.integer)
  ) |>
  select(
    area_level,
    area_code = mnemonic,
    total_population = `All Ages`,
    age_0_population = `Age 0`,
    age_1_population = `Age 1`,
    age_2_population = `Age 2`,
    age_3_population = `Age 3`,
    age_4_population = `Age 4`,
    age_5_population = `Age 5`,
    age_6_population = `Age 6`,
    age_7_population = `Age 7`,
    age_8_population = `Age 8`,
    age_9_population = `Age 9`,
    age_10_population = `Age 10`,
    age_11_population = `Age 11`,
    age_12_population = `Age 12`,
    age_13_population = `Age 13`,
    age_14_population = `Age 14`,
    age_15_population = `Age 15`,
    age_16_population = `Age 16`,
    age_17_population = `Age 17`,
    age_18_population = `Age 18`,
    ey_population,
    primary_population,
    secondary_population,
    young_population
  ) |>
  group_by(area_level, area_code) |>
  summarise(
    across(ends_with("_population"), sum)
  )
if (any(is.na(young_population))) warnings("Some records have NA values.")


# 4. Calculate percentages of population for each area
young_population <-
  young_population |>
  mutate(
    across(
      c(starts_with("age_"), "ey_population", "primary_population", "secondary_population", "young_population"),
      \(x) {
        janitor::round_half_up(x / total_population * 100, 5)
      },
      .names = "{.col}_percent"
    )
  )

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

# 7. Write the tables directly to the database
library(odbc)
library(dbplyr)

ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_area_populations", young_population, overwrite = TRUE)



# get data sources from staging database
daisy_area_insights_staging <- dbConnect(
    odbc::odbc(),
    "daisy",
    database = "area_insights_staging",
    driver = "ODBC Driver 17 for SQL Server"
)

data_sources <-
    tbl(
        daisy_area_insights_staging,
        in_schema(sql("dbo"), "_data_sources")
    ) |>
        collect() |>
    mutate(update_date = lubridate::force_tz(update_date, tzone = "Europe/London"))


# if the record already exists then update the update date and publication date (line 13)
# otherwise create the record
if (any(data_sources$publication_identifier == 'area_populations')){
  data_sources$update_date[data_sources$publication_identifier == 'area_populations'] <- as.POSIXct(Sys.time(), tz = "Europe/London")
  data_sources$publication_date[data_sources$publication_identifier == 'area_populations'] <- as.Date(publication_date_str, format = "%d %B %Y")

} else {
  new_row <- data.frame(publication_identifier = "area_populations", publication_name = "Mid-year population estimates",
    publisher = "Office for National Statistics, NOMIS", publication_url = "https://www.nomisweb.co.uk/sources/pest",
    publication_date = as.Date(publication_date_str, format = "%d %B %Y"),
    update_date = as.POSIXct(Sys.time(), tz = "Europe/London"),
    description_of_publication = "The midyear (30 June) estimates of population are based on results from the latest Census of Population with allowance for under-enumeration. Available at Local Authority level and small area by single year of age",
    geographies = "Local authority, middle layer super output area (MSOA)"
    )

  data_sources <- data_sources |> 
    add_row(new_row)
}

# write to data sources table
dbWriteTable(ai_staging_db, "_data_sources", data_sources, overwrite = TRUE)
