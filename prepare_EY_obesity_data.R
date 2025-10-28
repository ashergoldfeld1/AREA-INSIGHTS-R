
# This code prepares the obesity data for the EY tab
# Data from https://digital.nhs.uk/data-and-information/publications/statistical/national-child-measurement-programme/2023-24-school-year
# note: taking from the postcode of the school (not the child tho this is an option - Table 3b)
# note: Data for City of London have been combined with Hackney and data for Isles of Scilly have been combined with Cornwall in the data set to ensure the data are non-disclosive.
# so manually added these later

# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '05 November 2024'


# Load the required libraries.
library(readr)
library(dplyr)
library(stringr)
library(janitor)
library(readxl)
library(odbc)
library(dbplyr)

base::source("./qa_data_functions.r")

# data path
data_path <- "./data/ncmp-chil-meas-prog-eng-2023-24-tab.xlsx"

# There are header rows and notes at the bottom we dont want to import.
# These variables are the row indices where the data starts and stops
data_start_row_idx = 15
data_end_row_idx = 177

# number for quick data checks
n_msoa <- 6856
n_la <- 153
n_region <- 8

# There is a huge amount of gumph at the top of the excel so combining the headers
header1 <- read_excel(data_path, sheet = "Table 3a_R_UTLA", range = "A13:AH13", col_names = FALSE)
header2 <- read_excel(data_path, sheet = "Table 3a_R_UTLA", range = "A14:AH14", col_names = FALSE)

# Convert to character vectors
h1 <- as.character(header1[1, ])
h2 <- as.character(header2[1, ])

# Replace NA with empty string
h1[is.na(h1)] <- ""
h2[is.na(h2)] <- ""

# Combine the rows into one
combined_header <- paste(h1, h2, sep = " - ")

# Read in
ob_data <-
    read_excel(
        data_path,
        sheet = "Table 3a_R_UTLA",
        skip = data_start_row_idx,
        n_max = data_end_row_idx-data_start_row_idx,
        col_names = FALSE,
    )
colnames(ob_data) <- combined_header

# subset for the columns we want then rename
col_idx <- which(combined_header == "Overweight and obesity combined - Number")
ob_data_subset <- ob_data[, c(1, col_idx, col_idx + 1)] 

# remove filler rows with all NAs
ob_data_subset <- filter(ob_data_subset, rowSums(is.na(ob_data_subset)) != ncol(ob_data_subset)) 

ob_data_subset <- ob_data_subset %>% 
    rename(
        code_urn = "NA - Org code",
        pupil_count = "Overweight and obesity combined - Number",
        pupil_percent = "NA - Prevalence"
    ) %>%
    mutate(
      code_urn = case_when(
        code_urn %in% c("E12000003", "E12000001") ~ "E12000099",
        TRUE ~ code_urn
      )
    ) %>%
  group_by(code_urn) %>%
  summarise(
    pupil_count = sum(pupil_count, na.rm = TRUE),
    pupil_percent = mean(pupil_percent, na.rm = TRUE),
    .groups = 'drop'
  )

# need to manually add in city of london and isles of scilly
city_london <- c("E09000001",-999, -999)
isles_scilly <- c("E06000053",-999, -999)
ob_data_subset <- rbind(ob_data_subset, city_london, isles_scilly)


# Write the data to a CSV file
write_csv(ob_data_subset, file = "output/ey_obesity.csv")

# Write the table directly to the database
ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_db, "_ey_obesity", ob_data_subset, overwrite = TRUE)

# Update data sources table
publication_identifier="obesity"
card_title = "Children's overweight and obesity prevalence"
publication_name="Children's overweight and obesity prevalence" 
publisher="NHS"
publication_url="https://digital.nhs.uk/data-and-information/publications/statistical/national-child-measurement-programme" 
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication="Outcomes from the government's National Child Measurement Programme (NCMP) for England. It covers children in Reception (aged 4 to 5 years) and Year 6 (aged 10 to 11 years) in mainstream state-maintained schools in England. The report contains analyses of body mass index (BMI) classification rates by age, sex, deprivation and ethnicity, as well as geographic analyses.<br>
We show counts for overweight and obese children combined." 
geographies="National, regional, local authority (upper tier- and lower tier-)"

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, publication_date, update_date, description_of_publication, geographies)
