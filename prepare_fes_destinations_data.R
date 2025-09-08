#' This code prepares fes destinations data from Compare school and college performance in England using FES destinations guidance

#' Follow FES destinations guidance saved in the sharepoint to download and filter data from Compare school and college performance in England
#' https://ofsted365.sharepoint.com/:w:/r/sites/TM-AreaInsights/_layouts/15/Doc.aspx?sourcedoc=%7B3836C40D-29A0-4359-A458-F0B4812A82A8%7D&file=FES%20Destinations%20data%20(progression%20to%20HE%20or%20training).docx&action=default&mobileredirect=true
#' 
#' Inputs:
#'   Download from Compare school and college performance in England
#'   localauthority from the area insights staging table
#'   local authority codes lookup from the area insights staging table
#'
#' Outputs:
#'   Filters fes destinations data on the LA and NAT.
#'   Changes 'SP' - small percentage to 0 - aligned with FES team


# Load packages
library(dplyr)
library(readr)
library(stringr)
library(dbplyr)
library(DBI)
library(odbc)

source("qa_data_functions.r")

# Update this when there are new publications
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str_fes_destinations <- '27 February 2025'

# set this option to prevent scientific notation, e.g. 100000 converts to 1e+05
base::options("scipen" = 10)

# 1. Connection to database
daisy_area_insights_staging <- dbConnect(
    odbc::odbc(),
    "daisy",
    database = "area_insights_staging",
    driver = "ODBC Driver 17 for SQL Server"
)

# 2. Read in the data.
fes_destinations <-
  read_csv("./data/2023-2024_england_ks5-studest-he.csv") |>
  prep_fes_destinations_download(daisy_area_insights_staging = daisy_area_insights_staging)

# 6. Write the table to a CSV.
write_csv(fes_destinations, file = "output/fes_destinations.csv")

# 7. Write the table to the database.
# Must set up an ODBC connection to 'daisy' server.
daisy_area_insights_staging <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(daisy_area_insights_staging, "_fes_destinations", fes_destinations, overwrite = TRUE)

# Adding FES Destinations
publication_identifier="fes-destinations" 
card_title = "16-18 Destination measures" 
publication_name="16-18 Destination measures" 
publisher="Department for Education, Explore education statistics" 
publication_url="https://explore-education-statistics.service.gov.uk/find-statistics/16-18-destination-measures/" 
publication_date=as.Date(publication_date_str_fes_destinations, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication="The publication covers students who left 16 to 18 study by the end of the 2021/22 academic year and follows their destinations in the 2022/23 academic year." 
geographies="National, local authority" 

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, publication_date, update_date, description_of_publication, geographies)
