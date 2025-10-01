#' This code prepares data files of pupil attendance data
#' Web scrapes to get the most up to date data files urls
#' Urls for retrieving data from the dfe data catalogue https://explore-education-statistics.service.gov.uk/data-catalogue?themeId=ee1855ca-d1e1-4f04-a795-cbd61d326a1f&publicationId=9676af6b-d563-41f4-d071-08da8f468680&releaseVersionId=d1066982-3729-437f-b80b-08ddafe56cb4
#' 
#' lines 28-31 might need changing when the publication name changes (term identifier and dates)
#' 


library(rvest)
library(odbc)
library(dbplyr)
library(glue)
library(httr2)
library(jsonlite)

# set proxies
Sys.setenv(http_proxy = "http://proxy:8080") 
Sys.setenv(https_proxy = "http://proxy:8080")

source("qa_data_functions.R")
source("env_variables.R")
source("functions.R")


# url for the publication
base_url <- "https://explore-education-statistics.service.gov.uk/"
publication_link <- "find-statistics/pupil-attendance-in-schools/"

weekly_file_name <- "Pupil attendance since week commencing 09 September 2024 - weekly"
fsm_file_name <- "Pupil attendance between 06 January and 12 April 2025 by FSM - Spring term"
send_file_name <- "Pupil attendance between 06 January and 12 April 2025 by SEN - Spring term"
term_identifier <- "Spring term"


# Write the table directly to the database
ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")


# read the publication page
page <- read_html(paste0(base_url, publication_link))

# get the published date 
published_date <- web_scrape_publication_date(page)

current_time <- as.POSIXct(Sys.time(), tz = "Europe/London")

# setting up dataframe
data_log <- data.frame(data_name = character(),
        date = as.Date(character()),
        outcome = character()
        )


# Extract the data catalogue link
data_catalogue_page <- web_scrap_new_page(page, base_url, "Data catalogue")


#### PUPIL ATTENDANCE #####
# Extract the weekly pupil attendance link
data_weekly_page <- web_scrap_new_page(data_catalogue_page, base_url, weekly_file_name)

# read the weekly data page
weekly_download_url <- web_scrap_download_url(data_weekly_page)

# Checks to see if the url exists - 
# if it doesn't logs a message
# if it does Read and prep the weekly data.
weekly_result <- web_scrape_check_successful_download(weekly_download_url, "weekly_data", data_log)

weekly_data <- weekly_result$data
data_log <- weekly_result$data_log
weekly_outcome <- weekly_result$outcome


if (weekly_outcome == "S") {
  pupil_attendance <- weekly_data |>
          prep_attendance_weekly("Weekly")

  # check all LAs, regions and national rows are present
  output <- check_missing_area_codes(pupil_attendance, "code_urn", "all")

  # If there is any missing data the upload will stop and send a message to the AI teams channel
  if (output$pass) {
    # Write the data to a CSV file. These can be uploaded to the database into staging table, or checked for QA
    write_csv(pupil_attendance, file = "output/pupil_attendance.csv")

    dbWriteTable(ai_staging_db, "_pupil_attendance", pupil_attendance, overwrite = TRUE)
  } else {
    # Send an error message to Area Insights team channel
    send_webhook(teams_webhook_url, glue("Weekly attendance didn't contain all areas ({current_time})"))
  }
} else {
    # Send an error message to Area Insights team channel
    send_webhook(teams_webhook_url, glue("The weekly attendance data download failed ({current_time})"))
}




#### FSM and SEND #####
# Extract the fsm termly link
data_fsm_page <- web_scrap_new_page(data_catalogue_page, base_url, fsm_file_name)

# read the weekly data page
fsm_download_url <- web_scrap_download_url(data_fsm_page)


# Checks to see if the url exists - 
# if it doesn't logs a message
# if it does download fsm data
fsm_result <- web_scrape_check_successful_download(fsm_download_url, "fsm_data", data_log)

fsm_data <- fsm_result$data
data_log <- fsm_result$data_log
fsm_outcome <- fsm_result$outcome


# Extract the send termly link
data_send_page <- web_scrap_new_page(data_catalogue_page, base_url, send_file_name)

# read the send data page
send_download_url <- web_scrap_download_url(data_send_page)

# Checks to see if the url exists - 
# if it doesn't logs a message
send_result <- web_scrape_check_successful_download(send_download_url, "send_data", data_log)

send_data <- send_result$data
data_log <- send_result$data_log
send_outcome <- send_result$outcome


if (fsm_outcome == 'S' & send_outcome == 'S') {
  # Merge and format FSM and SEN attendance data
  fsm_sen_attendance <-
    prep_fsm_sen_attendance(
      fsm_data,
      send_data,
      term_identifier
    )
  new_row <- data.frame (
    data_name = c("fsm_send_data"),
    date = current_time,
    outcome = "Successfully processed")
  data_log <- rbind(data_log, new_row)

  # check all LAs, regions and national rows are present
  output <- check_missing_area_codes(fsm_sen_attendance, "code_urn", "all")

  # If there is any missing data the upload will stop and send a message to the AI teams channel
  if (output$pass) {
    # Save to csv
    write_csv(fsm_sen_attendance, file = "output/fsm_sen_attendance.csv")

    # Copy to SQL
    dbWriteTable(ai_staging_db, "_fsm_sen_attendance", fsm_sen_attendance, overwrite = TRUE)
  } else {
    # Send an error message to Area Insights team channel
    send_webhook(teams_webhook_url, glue("FSM/SEN attendance didn't contain all areas ({current_time})"))
  }
} else {
  new_row <- data.frame (
    data_name = c("fsm_send_data"),
    date = current_time,
    outcome = "Failed to process")
  data_log <- rbind(data_log, new_row)

  # Send an error message to Area Insights team channel
  send_webhook(teams_webhook_url, glue("The FSM/SEN attendance data upload failed ({current_time})"))
}


# Copy to SQL
dbWriteTable(ai_staging_db, "_attendance_logs", data_log, append = TRUE)


# update the data sources page if all the processing was successful
if (weekly_outcome == 'S' & fsm_outcome == 'S' & send_outcome == 'S') {
  publication_identifier = "pupil-attendance" 
  card_title = "Pupil attendance"
  publication_name = "Pupil attendance in schools"
  publisher = "Department for Education, Explore education statistics"
  publication_url = "https://explore-education-statistics.service.gov.uk/find-statistics/pupil-attendance-in-schools"
  publication_date = published_date
  update_date = current_time
  description_of_publication = 'Attendance rates of 5- to 15-year-old (compulsory school age) pupils in state-funded primary, secondary and special schools in England. <br>To understand how we calculated the values shown please refer to our <a class="govuk-link" href="__METHODOLOGY_URL__">methodology page</a>.'
  geographies = "National, regional, local authority"

  data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, publication_date, update_date, description_of_publication, geographies)
}
