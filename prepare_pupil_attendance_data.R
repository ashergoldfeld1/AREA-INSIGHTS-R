#' This code prepares data files of pupil attendance data

# 1. Load the required libraries.
library(readr)
library(dplyr)
library(stringr)

# 2. Read all the data.

pupil_attendance <- read_csv("./data/EES_weekly_data.csv") |>
  filter(
    geographic_level == "Local authority",
    education_phase == "Primary", "Special",
    
    time_identifier == "Week 37"
  ) |>
  select(
    time_identifier = time_identifier,
    la_code = new_la_code,
    education_phase = education_phase,
    attendance_perc = attendance_perc
  )


# Check NA

# 4. Calculate percentages of population for each area

# 5. Quick data checks

# 6. Write the data to a CSV file. These can be uploaded to the database into staging table, or checked for QA, or go to step 5.
write_csv(pupil_attendance, file = "output/pupil_attendance.csv")

# 7. Write the tables directly to the database
library(odbc)
library(dbplyr)

ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_pupil_attendance", pupil_attendance, overwrite = TRUE)
