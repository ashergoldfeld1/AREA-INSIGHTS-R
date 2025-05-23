# This code prepares the oral health data for the EY tab
# Data from https://www.gov.uk/government/statistics/oral-health-survey-of-5-year-old-schoolchildren-2024
# Many nulls because LAs didnt take part 

# need to install.packages("readODS")

# Load the required libraries.
library(readr)
library(dplyr)
library(stringr)
library(janitor)
library(readxl)
library(odbc)
library(dbplyr)
library(readODS)


# Load data
data_path <- "./data/NDEP_for_England_OH_Survey_5yr_2024_Results_v2.0.ods"
oral_data_national <- read_ods(data_path, sheet = 'COUNTRY_and_REGION', range = "A4:CZ5")
oral_data_regional <- read_ods(data_path, sheet = 'COUNTRY_and_REGION', skip = 7)
oral_data_la <- read_ods(data_path, sheet = 'UTLA', skip = 5)



Percentage d3mft>0