#' This code prepares data files of pupil attendance data
#' Web scrapes to get the most up to date data files urls
#' Urls for retrieving data from the dfe data catalogue https://explore-education-statistics.service.gov.uk/data-catalogue?themeId=ee1855ca-d1e1-4f04-a795-cbd61d326a1f&publicationId=9676af6b-d563-41f4-d071-08da8f468680&releaseVersionId=d1066982-3729-437f-b80b-08ddafe56cb4
#' 
#' lines 20-25 might need changing when the publication name changes (term identifier and dates)
#' 


library(rvest)
library(odbc)
library(dbplyr)
library(glue)
library(httr)
library(jsonlite)

# set proxies
Sys.setenv(http_proxy = "http://proxy:8080") 
Sys.setenv(https_proxy = "http://proxy:8080")

source("qa_data_functions.R")
source("env_variables.R")

print(teams_webhook_url)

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

current_time=as.POSIXct(Sys.time(), tz = "Europe/London")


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
if (!is.null(weekly_download_url) && length(weekly_download_url) > 0 && !is.na(weekly_download_url)) {
    pupil_attendance <- read_csv(weekly_download_url) |>
        prep_attendance_weekly("Weekly")

    # Write the data to a CSV file. These can be uploaded to the database into staging table, or checked for QA
    write_csv(pupil_attendance, file = "output/pupil_attendance.csv")

    dbWriteTable(ai_staging_db, "_pupil_attendance", pupil_attendance, overwrite = TRUE)

    data_log <- data.frame (
        data_name = c("weekly_data"),
        date = as.POSIXct(Sys.time(), tz = "Europe/London"),
        outcome = "Successfully processed")

    weekly_outcome <- "S"
} else {
    data_log <- data.frame (
        data_name = c("weekly_data"),
        date = as.POSIXct(Sys.time(), tz = "Europe/London"),
        outcome = "Failed to retrieve url")
    
    # Send an error message to Area Insights team channel
    message <- list(
      text = "Test",
      attachments = list(
        list(
        contentType = "application/vnd.microsoft.card.adaptive",
        content = list(
          `$schema` = "http://adaptivecards.io/schemas/adaptive-card.json",
          type = "AdaptiveCard",
          version = "1.0",
          body = list(
            list(type = "TextBlock", text = glue("The weekly attendance data upload failed ({current_time})"))
          )))))

    # Send the POST request
    response <- POST(
      url = teams_webhook_url,
      body = toJSON(message, auto_unbox = TRUE),
      encode = "json",
      content_type_json()
    )
}




#### FSM and SEND #####
# Extract the fsm termly link
data_fsm_page <- web_scrap_new_page(data_catalogue_page, base_url, fsm_file_name)

# read the weekly data page
fsm_download_url <- web_scrap_download_url(data_fsm_page)

write_csv(data.frame(fsm_download_url), file = "output/fsm_download_url.csv")


# Checks to see if the url exists - 
# if it doesn't logs a message
# if it does download fsm data
if (!is.null(fsm_download_url) && length(fsm_download_url) > 0 && !is.na(fsm_download_url))  {
    fsm_data <- read_csv(fsm_download_url)
    new_row <- data.frame (
        data_name = c("fsm_data"),
        date = as.POSIXct(Sys.time(), tz = "Europe/London"),
        outcome = "Successfully downloaded")
    data_log <- rbind(data_log, new_row)
    fsm_outcome <- 'S'
} else {
    new_row <- data.frame (
        data_name = c("fsm_data"),
        date = as.POSIXct(Sys.time(), tz = "Europe/London"),
        outcome = "Failed to retrieve url")
    data_log <- rbind(data_log, new_row)
    fsm_outcome <- 'F'
}

# Extract the send termly link
data_send_page <- web_scrap_new_page(data_catalogue_page, base_url, send_file_name)

# read the send data page
send_download_url <- web_scrap_download_url(data_send_page)

write_csv(data.frame(send_download_url), file = "output/send_download_url.csv")

# Checks to see if the url exists - 
# if it doesn't logs a message
# if it does download fsm data
if (!is.null(send_download_url) && length(send_download_url) > 0 && !is.na(send_download_url))  {
    sen_data <- read_csv(send_download_url)
    new_row <- data.frame (
        data_name = c("send_data"),
        date = as.POSIXct(Sys.time(), tz = "Europe/London"),
        outcome = "Successfully downloaded")
    data_log <- rbind(data_log, new_row)
    send_outcome <- 'S'
} else {
    new_row <- data.frame (
        data_name = c("send_data"),
        date = as.POSIXct(Sys.time(), tz = "Europe/London"),
        outcome = "Failed to retrieve url")
    data_log <- rbind(data_log, new_row)
    send_outcome <- 'F'
}


if (fsm_outcome == 'S' & send_outcome == 'S') {
  # Merge and format FSM and SEN attendance data
  fsm_sen_attendance <-
    prep_fsm_sen_attendance(
      fsm_data,
      sen_data,
      term_identifier
    )
  new_row <- data.frame (
    data_name = c("fsm_send_data"),
    date = as.POSIXct(Sys.time(), tz = "Europe/London"),
    outcome = "Successfully processed")
  data_log <- rbind(data_log, new_row)

  # Save to csv
  write_csv(fsm_sen_attendance, file = "output/fsm_sen_attendance2.csv")

  # Copy to SQL
  dbWriteTable(ai_staging_db, "_fsm_sen_attendance", fsm_sen_attendance, overwrite = TRUE)

} else {
  new_row <- data.frame (
    data_name = c("fsm_send_data"),
    date = as.POSIXct(Sys.time(), tz = "Europe/London"),
    outcome = "Failed to process")
  data_log <- rbind(data_log, new_row)

  # Send an error message to Area Insights team channel
  message <- list(
    text = "Test",
    attachments = list(
      list(
      contentType = "application/vnd.microsoft.card.adaptive",
      content = list(
        `$schema` = "http://adaptivecards.io/schemas/adaptive-card.json",
        type = "AdaptiveCard",
        version = "1.0",
        body = list(
          list(type = "TextBlock", text = glue("The FSM/SEN attendance data upload failed ({current_time})"))
        )))))

  # Send the POST request
  response <- POST(
    url = teams_webhook_url,
    body = toJSON(message, auto_unbox = TRUE),
    encode = "json",
    content_type_json()
  )
}


# Copy to SQL
dbWriteTable(ai_staging_db, "_attendance_logs", data_log, append = TRUE)


if (weekly_outcome == 'S' & fsm_outcome == 'S' & send_outcome == 'S') {
  #### DATA SOURCES #####
  # get data sources table from staging database
  data_sources <-
      tbl(
          ai_staging_db,
          in_schema(sql("dbo"), "_data_sources")
      ) |>
          collect() |>
      mutate(update_date = lubridate::force_tz(update_date, tzone = "Europe/London"))


  # Update data sources table
  # if the record already exists then update the update date and publication date (line 21)
  # otherwise create the record
  if (any(data_sources$publication_identifier == 'pupil_attendance')){
    data_sources$update_date[data_sources$publication_identifier == 'pupil_attendance'] <- as.POSIXct(Sys.time(), tz = "Europe/London")
    data_sources$publication_date[data_sources$publication_identifier == 'pupil_attendance'] <- published_date
  } else {
    new_row <- data.frame(publication_identifier = "pupil_attendance", publication_name = "Pupil attendance in schools",
      publisher = "Department for Education, Explore education statistics", publication_url = "https://explore-education-statistics.service.gov.uk/find-statistics/pupil-attendance-in-schools",
      publication_date = published_date,
      update_date = as.POSIXct(Sys.time(), tz = "Europe/London"),
      description_of_publication = "Attendance rates of 5 to 15 year old (i.e. compulsory school age) pupils in state-funded primary, secondary and special schools in England.",
      geographies = "National, regional, Local authority"
      )
    data_sources <- data_sources |> 
      add_row(new_row)
  }

  # write to data sources table
  dbWriteTable(ai_staging_db, "_data_sources", data_sources, overwrite = TRUE)
}
