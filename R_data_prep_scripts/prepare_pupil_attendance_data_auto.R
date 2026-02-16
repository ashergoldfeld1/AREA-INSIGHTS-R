#' This code prepares data files of pupil attendance data
#' Web scrapes to get the most up to date data files urls
#' Urls for retrieving data from the dfe data catalogue https://explore-education-statistics.service.gov.uk/data-catalogue?themeId=ee1855ca-d1e1-4f04-a795-cbd61d326a1f&publicationId=9676af6b-d563-41f4-d071-08da8f468680&releaseVersionId=d1066982-3729-437f-b80b-08ddafe56cb4
#' 
#' lines 28-31 might need changing when the publication name changes (term identifier and dates)
#' 


tryCatch({
  library(rvest)
  library(glue)
  library(httr2)
  library(jsonlite)

  source("./helpers/prep_data_functions.R")
  source("./helpers/qa_functions.R")
  source("./helpers/constants.R")
  source("./helpers/helper_functions.R")


  # url for the publication
  base_url <- "https://explore-education-statistics.service.gov.uk/"
  publication_link <- "find-statistics/pupil-attendance-in-schools/"

  weekly_file_name <- "Pupil attendance since week commencing 08 September 2025 - weekly"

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
  weekly_result <- web_scrape_check_successful_download(weekly_download_url, 
      "weekly_data", data_log, current_time)

  weekly_data <- weekly_result$data
  data_log <- weekly_result$data_log
  weekly_outcome <- weekly_result$outcome


  if (weekly_outcome == "S") {
    pupil_attendance <- weekly_data |>
            prep_attendance_weekly("Weekly")

    # check all LAs, regions and national rows are present
    output <- check_missing_area_codes(pupil_attendance, "code_urn", "la_national_region")

    # If there is any missing data the upload will stop and send a message to the AI teams channel
    if (output$pass) {
      # Write the data to a CSV file. These can be uploaded to the database into 
      # staging table, or checked for QA
      write_csv(pupil_attendance, file = "output/pupil_attendance.csv")

      dbWriteTable(daisy_area_insights_staging, "_pupil_attendance", 
          pupil_attendance, overwrite = TRUE)

      publication_identifier = "pupil-attendance" 
      card_title = "Pupil attendance (weekly)"
      publication_name = weekly_file_name
      publisher = "Department for Education, Explore education statistics"
      publication_url = "https://explore-education-statistics.service.gov.uk/find-statistics/pupil-attendance-in-schools"
      publication_date = as.Date(published_date, format = "%d %B %Y")
      update_date = current_time
      description_of_publication = 'Attendance rates of 5- to 15-year-old (compulsory school age) pupils in state-funded primary, secondary and special schools in England. <br>To understand how we calculated the values shown please refer to our <a class="govuk-link" href="__METHODOLOGY_URL__">methodology page</a>.'
      geographies = "National, regional, local authority"

      data_sources_update(publication_identifier, card_title, publication_name, publisher, 
          publication_url, publication_date, update_date, description_of_publication, geographies)
    } else {
      # Send an error message to Area Insights team channel
      send_webhook(teams_webhook_url, glue("Weekly attendance didn't contain all areas ({current_time})"))
    }
  } else {
      # Send an error message to Area Insights team channel
      send_webhook(teams_webhook_url, glue("The weekly attendance data download failed ({current_time})"))
  }

  # Copy to SQL
  dbWriteTable(daisy_area_insights_staging, "_attendance_logs", data_log, append = TRUE)}, 
  error = function(e) {  
    # In the event of an error, log the error and send a message to the Area Insights team channel
    source("./helpers/prep_data_functions.R")
    source("./helpers/constants.R")

    data_log <- data.frame(data_name = 'weekly_data',
        date = as.Date(current_time),
        outcome = 'TryCatch error'
        )
    dbWriteTable(daisy_area_insights_staging, "_attendance_logs", data_log, append = TRUE)

    send_webhook(teams_webhook_url, glue("The pupil attendance data prep script failed with the following error: {e} ({current_time})"))
  })