#' This code prepares data files of pupil attendance data

# 1. Load the required libraries.
library(readr)
library(dplyr)
library(tidyr)
library(stringr)
library(janitor)

source("qa_data_functions.r")

# 2. Read all the data.

pupil_attendance <-
  read_csv(unz(
    "./data/pupil-attendance-in-schools_2025-week-21.zip",
    "data/EES_weekly_data.csv"
  )) |>
  prep_attendance_weekly(21)

# 3. Read all data for FSM attendance.

fsm_data <-
  read_csv(unz(
    "./data/pupil-attendance-in-schools_2025-week-21.zip",
    "data/spr_fsm.csv"
  ))
 
# 4. Read all data for SEN attendance.

sen_data <-
  read_csv(unz(
    "./data/pupil-attendance-in-schools_2025-week-21.zip",
    "data/spr_sen.csv"
  ))


# 5. Merge and format FSM and SEN attendance data

fsm_sen_attendance <-
  prep_fsm_sen_attendance(
    fsm_data,
    sen_data,
    "Spring term"
  )
  

# 6. Write the data to a CSV file. These can be uploaded to the database into staging table, or checked for QA, or go to step 5.
write_csv(pupil_attendance, file = "output/pupil_attendance.csv")

# 7. Write the tables directly to the database
library(odbc)
library(dbplyr)

ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_pupil_attendance", pupil_attendance, overwrite = TRUE)

dbWriteTable(ai_staging_db, "_fsm_sen_attendance", fsm_sen_attendance, overwrite = TRUE)

