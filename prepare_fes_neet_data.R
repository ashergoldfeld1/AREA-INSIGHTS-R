#' Gets data from https://www.gov.uk/government/publications/neet-and-participation-local-authority-figures 
#' using the FES NEET guidanace https://ofsted365.sharepoint.com/:w:/r/sites/TM-AreaInsights/_layouts/15/Doc.aspx?sourcedoc=%7B3C63BF6A-BBF3-46E3-AC68-711BC18D77E4%7D&file=FES%20NEET%20data.docx&action=default&mobileredirect=true
#'
#' Inputs:
#'   Download from NEET and participation local authority figures
#'
#' Outputs:
#'   Filters FES NEET data on the LA and NAT

# Load packages
library(dplyr)
library(readr)
library(stringr)
library(tidyr)
library(odbc)
library(DBI)
library(janitor)

source("qa_data_functions.r")

# Update this when there are new publications
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str_fes_neet <- '17 July 2025'

# set this option to prevent scientific notation, e.g. 100000 converts to 1e+05
base::options("scipen" = 10)

# 2. Read in the data.
fes_neet <-
  read.csv("./data/ud_neet_characteristics.csv") |>
  prep_fes_neet_download()

# 6. Write the table to a CSV.
readr::write_excel_csv(fes_neet, file = "output/fes_neet.csv")

# 7. Write the table to the database.
# Must set up an ODBC connection to 'daisy' server.
daisy_area_insights_staging <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(daisy_area_insights_staging, "_fes_neet", fes_neet, overwrite = TRUE)

# Adding FES NEET
publication_identifier="fes-neet" 
card_title = "NEET and participation" 
publication_name="NEET and participation: local authority figures" 
publisher="Department for Education, Explore education statistics" 
publication_url="https://www.gov.uk/government/publications/neet-and-participation-local-authority-figures" 
publication_date=as.Date(publication_date_str_fes_neet, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication="Data showing the proportions of 16- and 17-year-olds in education and training and an estimate of those not in education, employment or training (NEET)." 
geographies="National, regional and local authority" 

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, publication_date, update_date, description_of_publication, geographies)

