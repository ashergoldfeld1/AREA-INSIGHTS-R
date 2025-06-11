#' This code prepares a data file of population data for, LAs and GORs for upload to the Area Insights database.

# 1. Load the required libraries.
library(readr)
library(dplyr)
library(stringr)
library(janitor)

base::source("./qa_data_functions.r")


# 2. Read the data.
sen_data <-
    read_csv(unz(
        "./data/special-educational-needs-in-england_2023-24.zip",
        "data/sen_phase_type_new.csv"
    )) |>
    prep_sen_area_download()


# quick check correct number of rows
n_la <- 153
n_region <- 8
n_national <- 1
n_count <- (n_la + n_region + n_national)

all_code_urn <- distinct(sen_data["code_urn"])

if (nrow(all_code_urn) != n_count) stop("Number of rows is incorrect.")


# 3. Write the data to a CSV file. This can be uploaded to the database into [dbo].[_sen_percent], or checked for QA, or go to step 5.
write_csv(sen_data, file = "output/sen_percent.csv")

# 6. Write the table directly to the database
library(odbc)
library(dbplyr)

ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_sen_percent", sen_data, overwrite = TRUE)
