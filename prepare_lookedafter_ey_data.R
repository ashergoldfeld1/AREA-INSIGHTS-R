# This code prepares the obesity data for the EY tab
# Data from https://explore-education-statistics.service.gov.uk/find-statistics/children-looked-after-in-england-including-adoptions/2024
# file name la_cla_on_31_march_by_characteristics.csv
# or from https://explore-education-statistics.service.gov.uk/data-catalogue/data-set/4cd4f681-d54b-4835-97dc-426bb6b7b99e


# Load the required libraries.
library(readr)
library(dplyr)
library(stringr)
library(janitor)
library(readxl)
library(odbc)
library(dbplyr)

# data path
data_path <- "./data/la_cla_on_31_march_by_characteristics.csv"


# get populations data from staging database
daisy_area_insights_staging <- dbConnect(
    odbc::odbc(),
    "daisy",
    database = "area_insights_staging",
    driver = "ODBC Driver 17 for SQL Server"
)

ey_populations_data <-
    tbl(
        daisy_area_insights_staging,
        in_schema(sql("dbo"), "_area_populations")
    ) |>
        collect()

# import data sheet
lookedafter_ey_data <-
  read_csv(
    data_path,
    col_types = cols(
        number = col_character()
    )
  ) %>%
  filter(
    time_period == 2024,
    cla_group == "Age group",
    characteristic %in% c("Under 1 year", "1 to 4 years"),
    !(geographic_level == "Regional" & region_name %in% c("Inner London", "Outer London")) # filter out the inner and outer london regions
  ) %>%
  mutate(number = as.character(number),
         number = ifelse(!grepl("^[0-9.]+$", number), -999, number),  # Replace non-numeric with -999 flag
         number = as.numeric(number),
    code_urn = case_when(
      geographic_level == "Local authority" ~ new_la_code,
      geographic_level == "Regional" ~ region_code,
      geographic_level == "National" ~ country_code,
    ),
    code_urn = case_when(
      code_urn %in% c("E12000003", "E12000001") ~ "E12000099",
      TRUE ~ code_urn
    )
  ) |>
  group_by(code_urn, characteristic) |>
  summarise(across(c(number),sum),
            .groups = 'drop'
  ) |>
  filter(!code_urn %in% c("E12000003", "E12000001", "E10000006", "E10000021")) %>%
  select(code_urn, characteristic, number)
  


# joined with the population estimates
lookedafter_ey_data_joined <- left_join(
    lookedafter_ey_data,
    ey_populations_data,
    by = c("code_urn" = "area_code")
    ) 
    
# do some manipulation to get the population percent
# percent is number cla of age group / total population of age group
final_df <- lookedafter_ey_data_joined %>%
  mutate(
    pupil_percent = ifelse(
      number == -999,
      -999,  # Leave as -999 if the number -999 (suppressed)
      ifelse(
        characteristic == "Under 1 year",
        (number / age_0_population) * 100, # if under 1 then just age 0 population
        (number / (age_1_population + age_2_population + age_3_population + age_4_population)) * 100) # if 1 to 4 then sum
      )
    ) %>%
    rename(age_group = characteristic) %>%
    select(code_urn, age_group, number, pupil_percent)
  
  
  
# quick check correct number of rows
n_la <- 153
n_region <- 8
n_national <- 1
n_count <- (n_la + n_region + n_national)*2

if (nrow(final_df) != n_count) stop("Number of rows is incorrect.")


# Write the data to a CSV file
write_csv(final_df, file = "output/looked_after_ey.csv")

# Write the table to the database
ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_db, "_lookedafter_ey_percent", final_df, overwrite = TRUE)
