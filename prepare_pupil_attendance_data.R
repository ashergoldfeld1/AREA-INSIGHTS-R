#' This code prepares data files of pupil attendance data

# 1. Load the required libraries.
library(readr)
library(dplyr)
library(tidyr)
library(stringr)
library(janitor)

# 2. Read all the data.

pupil_attendance <- read_csv("./data/EES_weekly_data.csv") |>
  filter(
    geographic_level == "Local authority",
    time_period == "2025",
    time_identifier == "Week 21",
    !education_phase %in% c("Total"),
  ) |>
  select(
    time_identifier = time_identifier,
    la_code = new_la_code,
    education_phase = education_phase,
    attendance_perc = attendance_perc
  ) |>
  pivot_wider(
    names_from = education_phase,
    values_from = attendance_perc
  ) |>
  mutate(
    Primary = as.numeric(ifelse(!grepl("^[0-9.]+$", Primary,), -999, Primary)),
    Secondary = as.numeric(ifelse(!grepl("^[0-9.]+$", Secondary), -999, Secondary)),
    Special = as.numeric(ifelse(!grepl("^[0-9.]+$", Special), -999, Special)),
    Primary = round_half_up(Primary, 2),
    Secondary = round_half_up(Secondary, 2),
    Special = round_half_up(Special, 2)
  )

# 3. Read all data for FSM attendance.

fsm_attendance <- read_csv("./data/aut_fsm.csv") |>
  filter(
    geographic_level == "Local authority",
    !education_phase %in% c("Total"),
    free_school_meals_indicator == "FSM eligible"
  ) |>
  select(
    time_period = time_period,
    time_identifier = time_identifier,
    la_code = new_la_code,
    education_phase = education_phase,
    attendance_perc = attendance_perc
  ) |>
  pivot_wider(
    names_from = education_phase,
    values_from = attendance_perc
  ) |>
  mutate(
    Primary = as.numeric(ifelse(!grepl("^[0-9.]+$", Primary,), -999, Primary)),
    Secondary = as.numeric(ifelse(!grepl("^[0-9.]+$", Secondary), -999, Secondary)),
    Special = as.numeric(ifelse(!grepl("^[0-9.]+$", Special), -999, Special)),
    Primary = round_half_up(Primary, 2),
    Secondary = round_half_up(Secondary, 2),
    Special = round_half_up(Special, 2)
  ) |>
  rename(
    primary_attendance_perc_fsm = Primary,
    secondary_attendance_perc_fsm = Secondary,
    special_attendance_perc_fsm = Special
  )
  
 
# 4. Read all data for SEN attendance.

sen_attendance <- read_csv("./data/aut_sen.csv") |>
  filter(
    geographic_level == "Local authority",
    !education_phase %in% c("Total"),
    sen == "SEN support"
    
  ) |>
  select(
    time_period = time_period,
    time_identifier = time_identifier,
    la_code = new_la_code,
    education_phase = education_phase,
    attendance_perc = attendance_perc
  ) |>
  pivot_wider(
    names_from = education_phase,
    values_from = attendance_perc
  ) |>
  mutate(
    Primary = as.numeric(ifelse(!grepl("^[0-9.]+$", Primary,), -999, Primary)),
    Secondary = as.numeric(ifelse(!grepl("^[0-9.]+$", Secondary), -999, Secondary)),
    Special = as.numeric(ifelse(!grepl("^[0-9.]+$", Special), -999, Special)),
    Primary = round_half_up(Primary, 2),
    Secondary = round_half_up(Secondary, 2),
    Special = round_half_up(Special, 2)
  ) |>
  rename(
    primary_attendance_perc_sen = Primary,
    secondary_attendance_perc_sen = Secondary,
    special_attendance_perc_sen = Special
  )

# 5. Merge and format FSM and SEN attendance data

fsm_sen_attendance <- fsm_attendance %>% 
  left_join(sen_attendance, by=c("time_period", "time_identifier", "la_code")) %>%
  select(time_period, time_identifier, la_code, primary_attendance_perc_fsm, secondary_attendance_perc_fsm, special_attendance_perc_fsm, primary_attendance_perc_sen, secondary_attendance_perc_sen, special_attendance_perc_sen)

# 6. Write the data to a CSV file. These can be uploaded to the database into staging table, or checked for QA, or go to step 5.
write_csv(pupil_attendance, file = "output/pupil_attendance.csv")

# 7. Write the tables directly to the database
library(odbc)
library(dbplyr)

ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_pupil_attendance", pupil_attendance, overwrite = TRUE)

dbWriteTable(ai_staging_db, "_fsm_sen_attendance", fsm_sen_attendance, overwrite = TRUE)

