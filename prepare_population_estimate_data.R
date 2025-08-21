#' This code prepares data files of young and ey population data for MSOAs, LAs and GORs for upload to the Area Insights Staging database.
#' Then also updates the data sources table on AI staging with the publication date (line 13)
#' and update date (whenever it was ran)

# 1. Load the required libraries.
library(readr)
library(dplyr)
library(stringr)
library(odbc)
library(dbplyr)

# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str_msoa <- '12 March 2025'
publication_date_str_la <- '30 July 2025'

base::source("./qa_data_functions.r")

n_msoa <- 6856
n_la <- 153
n_region <- 8


# 2. Read all the data.

msoa_population <-
  read_csv(
    "./data/msoa-population-estimate.csv",
    skip = 6,
    n_max = 7264
  ) 

la_population <-
  read_csv(
    "./data/la-population-estimate.csv",
    skip = 5,
    n_max = 231
  ) 

young_population <- prep_area_populations_download(msoa_population, la_population)

# 5. Quick data checks
count_msoa <- nrow(filter(young_population, area_level == "MSOA"))
count_la <- nrow(filter(young_population, area_level == "UTLA"))
count_rgn <- nrow(filter(young_population, area_level == "RGN"))
count_ctry <- nrow(filter(young_population, area_level == "CTRY"))
if (count_msoa != n_msoa) stop("Number of MSOAs is incorrect.")
if (count_la != n_la) stop("Number of LAs is incorrect.")
if (count_rgn != n_region) stop("Number of regions is incorrect.")
if (count_ctry != 1) stop("Number of countries is incorrect.")

# 6. Write the data to a CSV file. These can be uploaded to the database into staging table, or checked for QA, or go to step 5.
write_csv(young_population, file = "output/young_population.csv")

# 7. Write the tables directly to the database
ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_area_populations", young_population, overwrite = TRUE)




# Update data sources table
publication_identifier = "area_populations_msoa"
card_title = "MSOA Population estimates"
publication_name = "Mid-year population estimates"
publisher = "Office for National Statistics, NOMIS"
publication_url = "https://www.nomisweb.co.uk/datasets/pestoa2021"
publication_date = as.Date(publication_date_str_msoa, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication = "The midyear (30 June) estimates of population are based on results from the latest Census of Population with allowance for under-enumeration. Available at Local Authority level and small area by single year of age"
geographies = "Middle layer super output area (MSOA)"

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, published_date, current_time, description_of_publication, geographies)

publication_identifier = "area_populations_la"
card_title = "LA Population estimates"
publication_name = "Mid-year population estimates"
publisher = "Office for National Statistics, NOMIS"
publication_url = "https://www.nomisweb.co.uk/datasets/pestsyoala"
publication_date = as.Date(publication_date_str_la, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication = "The midyear (30 June) estimates of population are based on results from the latest Census of Population with allowance for under-enumeration. Available at Local Authority level and small area by single year of age"
geographies = "Local authority, Regional, National"

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, published_date, current_time, description_of_publication, geographies)


# write to data sources table
dbWriteTable(ai_staging_db, "_data_sources", data_sources, overwrite = TRUE)
