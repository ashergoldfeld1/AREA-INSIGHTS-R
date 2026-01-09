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


# sort out regional data
oral_data_regional <- oral_data_regional %>% 
    rename(
        code_urn = `Region code`,
        examined = `Examined`,
        pupil_percent = `Percentage d3mft>0`
        ) %>%
    mutate(
      code_urn = case_when(
        code_urn %in% c("E12000003", "E12000001") ~ "E12000099",
        TRUE ~ code_urn
      ),
      percent_examined = round((examined / `5 year old population estimate (mid 2022)`) *100, 2)
    ) %>%
    group_by(code_urn) %>%
    summarise(
        pupil_percent = mean(pupil_percent, na.rm = TRUE),
        examined = sum(examined, na.rm = TRUE),
        percent_examined = mean(percent_examined, na.rm = TRUE),
        .groups = 'drop'
    ) %>%
    select(
      code_urn, examined, percent_examined, pupil_percent
    ) 



# sort out la data
oral_data_la <- oral_data_la %>% 
    rename(
        code_urn = `Upper tier LA code`,
        examined = `Examined`,
        pupil_percent = `Percentage d3mft>0`
        ) %>% 
    mutate(across(everything(), ~ {
      x <- as.character(.)
      x[x == "c"] <- -999
      type.convert(x, as.is = TRUE)  # Convert back to numeric
    }),
    percent_examined = ifelse(
      examined == -999,
      -999,  # if data is suppressed dont calc the percentage leave as -999 flag
      round((examined / `5 year old population estimate (mid 2022)`) * 100, 2)
    )) %>%
    select(
      code_urn, examined, percent_examined, pupil_percent
    )


# join tables together
oral_data <- rbind(oral_data_regional,oral_data_la)

# quick check correct number of rows
n_la <- 153
n_region <- 8
n_national <- 1
n_count <- n_la + n_region + n_national

if (nrow(oral_data) != n_count) stop("Number of rows is incorrect.")

# Process and combine data using the function from qa_data_functions.R
oral_data <- prep_ey_oral_download()

# Write the data to a CSV file
write_csv(oral_data, file = "output/ey_oral_health.csv")

# Write the table directly to the database
dbWriteTable(daisy_area_insights_staging, "_ey_oral_health", oral_data, overwrite = TRUE)

# Update data sources table
publication_identifier="oral-health" 
card_title = "Oral health"
publication_name="Oral health" 
publisher="Office for Health Improvement and Disparities" 
publication_url="https://www.gov.uk/government/statistics/oral-health-survey-of-5-year-old-schoolchildren-2024/national-dental-epidemiology-programme-ndep-for-england-oral-health-survey-of-5-year-old-schoolchildren-2024" 
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication='Outcomes from the National Dental Epidemiology Programme oral health survey of 5-year-old schoolchildren in England. The data was collected during the 2023/24 school year. This data is the source for the dental indicator (percentage of 5-year-olds with visually obvious dentinal decay). In total, 130 out of 153 upper tier local authorities commissioned the survey. <br>To understand how we calculated the values shown please refer to our <a class="govuk-link" href="__METHODOLOGY_URL__">methodology page</a>.' 
geographies="National, regional, local authority (upper tier- and lower tier-), integrated care board" 

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, publication_date, update_date, description_of_publication, geographies)
