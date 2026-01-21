#' This script prepares the Funded Early Education and Childcare publication data 
#' and writes it to the area_insights_staging database.
#' This file combines the old prepare_early_years_pupil_premium.R and prepare_ey_funded_takeup.R
#' 
#' Data source:
#' Follow links to the download from this page
#' https://explore-education-statistics.service.gov.uk/find-statistics/funded-early-education-and-childcare


# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '31 July 2025'


library(readr)


# import functions 
source("./helpers/constants.R")
source("./helpers/prep_data_functions.R")


###### Early Years Pupil Premium #######

# read and process data
eypp_data <- read_csv(unz(
  "data/funded-early-education-and-childcare_2025.zip",
  "data/3_early_years_provision_disadvantaged_children_2018_2025.csv"
  )) |>
  prep_ey_pp_area_download()

# Write the data out to a CSV file
write_csv(eypp_data, file = "output/early_years_pupil_premium.csv")

# write to database
dbWriteTable(ai_db, "_early_years_pupil_premium", eypp_data, overwrite = TRUE)


# Add to data sources table
publication_identifier <- "early-years-pupil-premium"
card_title <- "Pupil premium early years"
publication_name <- "Funded early education and childcare"
publisher <- "Department for Education, Explore education statistics"
publication_url <- "https://explore-education-statistics.service.gov.uk/find-statistics/funded-early-education-and-childcare/"
publication_date <- as.Date(publication_date_str, format = "%d %B %Y")
update_date <- as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication <- "Numbers and percentages of early years pupils allocated the pupil premium by the local authority."
geographies <- "Local authority"

data_sources_update(
  publication_identifier, 
  card_title, 
  publication_name, 
  publisher, 
  publication_url,
  publication_date, 
  update_date, 
  description_of_publication, 
  geographies
  )


###### Early Years Funded Take up #######

ey_funded_takeup_data <- read_csv(unz(
  "data/funded-early-education-and-childcare_2025.zip",
  "data/1_early_years_provision_children_registered_2018_2025.csv"
  )) |>
  prep_ey_funded_takeup_download()


# Write the data to a CSV file
write_csv(ey_funded_takeup_data, file = "output/ey_funded_takeup.csv")

# Write the table directly to the database
dbWriteTable(ai_db, "_ey_funded_takeup", ey_funded_takeup_data, overwrite = TRUE)

# Update data sources table
publication_identifier <- "early-years-registered-takeup"
card_title <- "Early years registered and take-up rates"
update_date <- as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication <- 'Number and percentage of eligible children registered for government-funded early years provision by age. 
  <br>To understand how we calculated the values shown please refer to our 
  <a class="govuk-link" href="__METHODOLOGY_URL__">methodology page</a>.'
geographies <- "National, regional, local authority"

data_sources_update(
  publication_identifier, 
  card_title, 
  publication_name, 
  publisher, 
  publication_url,
  publication_date, 
  update_date, 
  description_of_publication, 
  geographies
  )