#' This code prepares data files of pupil attendance data
# urls for retrieving data from the dfe data catalogue https://explore-education-statistics.service.gov.uk/data-catalogue?themeId=ee1855ca-d1e1-4f04-a795-cbd61d326a1f&publicationId=9676af6b-d563-41f4-d071-08da8f468680&releaseVersionId=d1066982-3729-437f-b80b-08ddafe56cb4

# 1. Load the required libraries.
library(readr)
library(dplyr)
library(tidyr)
library(stringr)
library(janitor)

# set proxies
Sys.setenv(http_proxy = "http://proxy:8080") 
Sys.setenv(https_proxy = "http://proxy:8080")

source("qa_data_functions.r")

# 2. Read all the data.

#pupil_attendance <-
 # read_csv(unz(
 #   "./data/pupil-attendance-in-schools_2025-week-21.zip",
  #  "data/EES_weekly_data.csv"
 # )) |>
 # prep_attendance_weekly(21)
pupil_attendance <- read.csv("https://explore-education-statistics.service.gov.uk/data-catalogue/data-set/4b1aec3a-3d15-4696-8865-4606df4ed507/csv") |>
    prep_attendance_weekly(paste("Week", max(as.numeric(sub("Week ", "", pupil_attendance$time_identifier)))))


# 3. Read all data for FSM attendance.

# fsm_data <-
#   read_csv(unz(
#     "./data/pupil-attendance-in-schools_2025-week-21.zip",
#     "data/spr_fsm.csv"
#   ))
fsm_data <- read.csv("https://explore-education-statistics.service.gov.uk/data-catalogue/data-set/0b31faa2-0625-44a4-9356-fc275c14fdd5/csv")


# 4. Read all data for SEN attendance.

# sen_data <-
#   read_csv(unz(
#     "./data/pupil-attendance-in-schools_2025-week-21.zip",
#     "data/spr_sen.csv"
#   ))
sen_data <- read.csv("https://explore-education-statistics.service.gov.uk/data-catalogue/data-set/736fb41a-9bee-486a-856a-4c1f36cc443b/csv")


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

