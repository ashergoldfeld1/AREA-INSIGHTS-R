#' This script prepares the Further Education and Skills (FES) not in education, employment or training (NEET) data
#' for upload to the Area Insights staging database.
#'
#' Data source:
#' [Participation in education, training and NEET age 16 to 17 by local authority](https://www.gov.uk/government/publications/neet-and-participation-local-authority-figures)
#' using the unz function to read from a zipped CSV file.
#' Guidance:
#' [FES NEET guidance](https://ofsted365.sharepoint.com/:w:/r/sites/TM-AreaInsights/_layouts/15/Doc.aspx?sourcedoc=%7B3C63BF6A-BBF3-46E3-AC68-711BC18D77E4%7D&file=FES%20NEET%20data.docx&action=default&mobileredirect=true)
#'
#' Returns a data frame with the FES NEET data.

# Load packages
library(readr)

source("./helpers/constants.R")
source("./helpers/prep_data_functions.R")

# Update this when there are new publications
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str_fes_neet <- '17 July 2025'

# 1. Read in the data.
fes_neet <-
  read_csv(unz(
    "./data/participation-in-education-training-and-neet-age-16-to-17-by-local-authority_2024-25.zip",
    "data/ud_neet_characteristics.csv"
  )) |>
  prep_fes_neet_download()

# 2. Write the table to a CSV.
write_csv(fes_neet, file = "output/fes_neet.csv")

# 3. Write the table to the database.
dbWriteTable(daisy_area_insights_staging, "_fes_neet", fes_neet, overwrite = TRUE)

# 4. Adding FES NEET to the data_sources table
publication_identifier="fes-neet" 
card_title = "Further education and skills NEET and participation rates" 
publication_name="Further education and skills NEET and participation rates: local authority figures" 
publisher="Department for Education, Explore education statistics" 
publication_url="https://www.gov.uk/government/publications/neet-and-participation-local-authority-figures" 
publication_date=as.Date(publication_date_str_fes_neet, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication="Data showing the proportions of 16- and 17-year-olds in education or training and an estimate of those not in education, employment or training (NEET)." 
geographies="National, regional and local authority" 

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, publication_date, update_date, description_of_publication, geographies)
