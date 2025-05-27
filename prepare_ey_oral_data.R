# This code prepares the oral health data for the EY tab
# Data from https://www.gov.uk/government/statistics/oral-health-survey-of-5-year-old-schoolchildren-2024
# Many nulls because LAs didnt take part 

# need to install.packages("readODS")

# Load the required libraries.
library(readr)
library(dplyr)
library(stringr)
library(janitor)
library(readxl)
library(odbc)
library(dbplyr)
library(readODS)


# Load data
data_path <- "./data/NDEP_for_England_OH_Survey_5yr_2024_Results_v2.0.ods"
oral_data_regional <- read_ods(data_path, sheet = 'COUNTRY_and_REGION', skip = 7)
oral_data_la <- read_ods(data_path, sheet = 'UTLA', skip = 5) # includes national as well


# sort out regional data
oral_data_regional <- oral_data_regional %>% 
    rename(
        code_urn = `Region code`,
        examined = `Examined`,
        pupil_percent = `Percentage d3mft>0`
        ) %>%
    mutate(
      code_urn = case_when(
        code_urn %in% c("E12000003", "E12000001") ~ "E12000099",
        TRUE ~ code_urn
      ),
      percent_examined = round((examined / `5 year old population estimate (mid 2022)`) *100, 2)
    ) %>%
    group_by(code_urn) %>%
    summarise(
        pupil_percent = mean(pupil_percent, na.rm = TRUE),
        examined = sum(examined, na.rm = TRUE),
        percent_examined = mean(percent_examined, na.rm = TRUE),
        .groups = 'drop'
    ) %>%
    select(
      code_urn, examined, percent_examined, pupil_percent
    ) 



# sort out la data
oral_data_la <- oral_data_la %>% 
    rename(
        code_urn = `Upper tier LA code`,
        examined = `Examined`,
        pupil_percent = `Percentage d3mft>0`
        ) %>% 
    mutate(across(everything(), ~ {
      x <- as.character(.)
      x[x == "c"] <- -999
      type.convert(x, as.is = TRUE)  # Convert back to numeric
    }),
    percent_examined = ifelse(
      examined == -999,
      -999,  # if data is suppressed dont calc the percentage leave as -999 flag
      round((examined / `5 year old population estimate (mid 2022)`) * 100, 2)
    )) %>%
    select(
      code_urn, examined, percent_examined, pupil_percent
    )


# join tables together
oral_data <- rbind(oral_data_regional,oral_data_la)

# quick check correct number of rows
n_la <- 153
n_region <- 8
n_national <- 1
n_count <- n_la + n_region + n_national

if (nrow(oral_data) != n_count) stop("Number of rows is incorrect.")


# Write the data to a CSV file
write_csv(oral_data, file = "output/ey_oral_health.csv")

# Write the table directly to the database
ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_db, "_ey_oral_health", oral_data, overwrite = TRUE)