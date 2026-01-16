#' This code prepares two data files of population data for children looked after (CLA)
#' for each LA and then aggregated over each age group for upload to the 
#' Area Insights database.
#' 
#' Data .zip file download can be found here:
#' https://explore-education-statistics.service.gov.uk/find-statistics/children-looked-after-in-england-including-adoptions/2025 
#' 

# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '26 November 2025'

source("./helpers/prep_data_functions.R")
source("./helpers/constants.R")

data_path <- "./data/children-looked-after-in-england-including-adoptions_2025.zip"


######################
#### All CLA ####
######################

# Read the data.
lookedafter_data <-
    read_csv(unz(
        data_path,
        "data/cla_number_and_rate_per_10k_children.csv"
    )) |>
    prep_lookedafter_area_download(
        population_type_name = "Children looked after on 31 March each year"
    )

# Write the data to a CSV file. 
write_csv(lookedafter_data, file = "output/looked_after.csv")

# Write the table directly to the database
dbWriteTable(daisy_area_insights_staging, "_lookedafter_percent", 
    lookedafter_data, overwrite = TRUE)



######################
#### By age group ####
######################

# import data sheet
lookedafter_ag_data <-
  read_csv(unz(
    data_path,
    "data/la_cla_on_31_march_by_characteristics.csv"
  )) |>
  prep_lookedafter_agegroup_download()
  
# Write the data to a CSV file
write_csv(lookedafter_ag_data, file = "output/looked_after_agegroup.csv")

# Write the table directly to the database
dbWriteTable(daisy_area_insights_staging, "_lookedafter_agegroup_percent",
    lookedafter_ag_data, overwrite = TRUE)


######################
#### Data sources ####
######################
# Update data sources table
publication_identifier="children-looked-after"
card_title = "Children looked after"
publication_name="Children looked after in England including adoptions"
publisher="Department for Education, Explore education statistics"
publication_url="https://explore-education-statistics.service.gov.uk/find-statistics/children-looked-after-in-england-including-adoptions"
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication="Information on children looked after in England, including numbers of looked-after-children who are adopted or care leavers, and numbers who were missing from their placement. This data is taken from the annual data collection by local authorities in England."
geographies="Local authority" 

data_sources_update(publication_identifier, card_title, publication_name, publisher, 
    publication_url, publication_date, update_date, description_of_publication, geographies)