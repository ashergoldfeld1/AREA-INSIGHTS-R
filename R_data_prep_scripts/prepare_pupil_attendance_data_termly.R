#' This code prepares data files of pupil attendance termly data
# urls for retrieving data from the dfe data catalogue https://explore-education-statistics.service.gov.uk/data-catalogue?themeId=ee1855ca-d1e1-4f04-a795-cbd61d326a1f&publicationId=9676af6b-d563-41f4-d071-08da8f468680&sortBy=newest&latestOnly=false

# Load the required functions and variables
source("./helpers/prep_data_functions.R")
source("./helpers/env_variables.R")
source("./helpers/qa_functions.R")
source("./helpers/constants.R")
source("./helpers/helper_functions.R")

library(glue)

# variables which will change with the new termly publication
fsm_file_name <- "Pupil attendance between 08 September and 20 December 2025 by FSM - Autumn term"
send_file_name <- "Pupil attendance between 08 September and 20 December 2025 by SEN - Autumn term"
term_identifier <- "Autumn term"
## Get the dataset download url from the publication page
fsm_download_url <- 'https://explore-education-statistics.service.gov.uk/data-catalogue/data-set/143e7ba6-fa08-43a0-b8ea-e8830307434d/csv'
send_download_url <- 'https://explore-education-statistics.service.gov.uk/data-catalogue/data-set/c4f3e40d-a038-464c-9740-062a2a1a420e/csv'

# get the published date 
published_date <- '05 February 2026'

current_time <- as.POSIXct(Sys.time(), tz = "Europe/London")

# setting up dataframe
data_log <- data.frame(data_name = character(),
        date = as.Date(character()),
        outcome = character()
        )

#### FSM and SEND #####

# Checks to see if the url exists - 
# if it doesn't logs a message
# if it does download fsm data
fsm_result <- web_scrape_check_successful_download(fsm_download_url, "fsm_data", data_log, current_time)

fsm_data <- fsm_result$data
data_log <- fsm_result$data_log
fsm_outcome <- fsm_result$outcome



# Checks to see if the url exists - 
# if it doesn't logs a message
send_result <- web_scrape_check_successful_download(send_download_url, "send_data", data_log, current_time)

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
  output <- check_missing_area_codes(fsm_sen_attendance, "code_urn", "la_national_region")

  # If there is any missing data the upload will stop and send a message to the AI teams channel
  if (output$pass) {
    # Save to csv
    write_csv(fsm_sen_attendance, file = "output/fsm_sen_attendance.csv")

    # Copy to SQL
    dbWriteTable(daisy_area_insights_staging, "_fsm_sen_attendance", fsm_sen_attendance, overwrite = TRUE)

    # update the data sources page if all the processing was successful
    publication_identifier = "pupil-attendance-termly" 
    card_title = "Pupil attendance (termly)"
    publication_name = glue("Pupil attendance in schools by FSM and SEN - {term_identifier}")
    publisher = "Department for Education, Explore education statistics"
    publication_url = "https://explore-education-statistics.service.gov.uk/find-statistics/pupil-attendance-in-schools"
    publication_date = as.Date(published_date, format = "%d %B %Y")
    update_date = current_time
    description_of_publication = glue('Termly attendance rates of 5- to 15-year-old (compulsory school age) pupils in state-funded primary, secondary and special schools in England. The data comes from the data sets titled "{fsm_file_name}" and "{send_file_name}". <br>To understand how we calculated the values shown please refer to our <a class="govuk-link" href="__METHODOLOGY_URL__">methodology page</a>.')
    geographies = "National, regional, local authority"

    data_sources_update(publication_identifier, card_title, publication_name, publisher, 
        publication_url, publication_date, update_date, description_of_publication, geographies)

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


# Copy attendance logs to SQL
dbWriteTable(daisy_area_insights_staging, "_attendance_logs", data_log, append = TRUE)