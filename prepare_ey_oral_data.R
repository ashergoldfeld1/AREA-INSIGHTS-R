# EY Oral Health Data
# =============================================================================
# This script downloads, cleans, and prepares the Early Years (EY) oral health
# survey data for 5-year-old schoolchildren in England.
#
# Data includes Local Authority (LA) level participation and oral health measures.
# Note: Many NULLs exist because some LAs did not participate in the survey.
#
# Data source:
#   https://www.gov.uk/government/statistics/oral-health-survey-of-5-year-old-schoolchildren-2024
#
# Publication date should be updated each year when a new survey is released.
# The 'constants.R' file contains any numeric or configuration constants.
# The 'qa_data_functions.r' file contains helper functions to process and 
# arrange the data (e.g., prep_ey_oral_download()).

publication_date_str <- '05 March 2025'

# Load the required libraries and functions.
source("./qa_data_functions.r")
source("./helpers/constants.R")

# Load data
data_path <- "./data/NDEP_for_England_OH_Survey_5yr_2024_Results_v2.0.ods"
oral_data_regional <- read_ods(data_path, sheet = 'COUNTRY_and_REGION', skip = 7)
oral_data_la <- read_ods(data_path, sheet = 'UTLA', skip = 5) # includes national as well

# Process and combine data using the function from qa_data_functions.R
oral_data <- prep_ey_oral_download(oral_data_regional, oral_data_la)

# Write the data to a CSV file
write_csv(oral_data, file = "output/ey_oral_health.csv")

# Write the table directly to the database
dbWriteTable(daisy_area_insights_staging, "_ey_oral_health", oral_data, overwrite = TRUE)

# Update data sources table
publication_identifier="oral-health" 
card_title = "Oral health"
publication_name="Oral health" 
publisher="Office for Health Improvement and Disparities" 
publication_url="https://www.gov.uk/government/statistics/oral-health-survey-of-5-year-old-schoolchildren
  -2024/national-dental-epidemiology-programme-ndep-for-england-oral-health-survey-of-5-year-old-schoolchildren-2024" 
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication='Outcomes from the National Dental Epidemiology Programme oral health survey 
  of 5-year-old schoolchildren in England. The data was collected during the 2023/24 school year. 
  This data is the source for the dental indicator (percentage of 5-year-olds with visually obvious 
  dentinal decay). In total, 130 out of 153 upper tier local authorities commissioned the survey. 
  <br>To understand how we calculated the values shown please refer to our <a class="govuk-link" 
  href="__METHODOLOGY_URL__">methodology page</a>.' 
geographies="National, regional, local authority (upper tier- and lower tier-), integrated care board" 

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, 
  publication_date, update_date, description_of_publication, geographies)
