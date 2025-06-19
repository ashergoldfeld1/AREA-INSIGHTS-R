#' This code prepares two data files of population data for LAs and GORs for upload to the Area Insights database.
#' For the children looked after from the DfE dataset

# 1. Load the required libraries.
library(readr)
library(dplyr)
library(stringr)
library(odbc)
library(dbplyr)


base::source("./qa_data_functions.r")

data_path <- "./data/children-looked-after-in-england-including-adoptions_2024.zip"


######################
#### All CLA ####
######################

# 2. Read the data.
lookedafter_data <-
  read_csv(unz(
    data_path,
    "data/cla_number_and_rate_per_10k_children.csv"
  )) |>
  prep_lookedafter_area_download()


# 3. Write the data to a CSV file. This can be uploaded to the database into [dbo].[_population], or checked for QA, or go to step 5.
write_csv(lookedafter_data, file = "output/looked_after.csv")

# 6. Write the table directly to the database
ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_lookedafter_percent", lookedafter_data, overwrite = TRUE)



######################
#### By age group ####
######################

# import data sheet
lookedafter_ag_data <-
  read_csv(unz(
    data_path,
    "data/la_cla_on_31_march_by_characteristics.csv"
  )) %>%
  prep_lookedafter_agegroup_download()

# Write the data to a CSV file. This can be uploaded to the database or checked for QA, or go to step 5.
write_csv(lookedafter_ag_data, file = "output/looked_after_agegroup.csv")

ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

# Write the table directly to the database
dbWriteTable(ai_staging_db, "_lookedafter_agegroup_percent", lookedafter_ag_data, overwrite = TRUE)

