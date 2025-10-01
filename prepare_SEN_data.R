#' This code prepares a data file of population data for, LAs and GORs for upload to the Area Insights database.
#' Prepares from the DfE publication on SEND and the EHC plan by age
#' #' Update the publication date string on line 11
#' Outputs:
#'   - table by phase
#'   - table by age group


# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '12 June 2025'


# 1. Load the required libraries.
library(readr)
library(odbc)
library(dbplyr)


# import functions 
base::source("./qa_data_functions.r")


##################
## SEN by phase ##
##################

# 2. Read the data.
sen_data <-
    read_csv(unz(
        "./data/special-educational-needs-in-england_2024-25.zip",
        "data/sen_phase_type_.csv"
    )) |>
    prep_sen_area_download()


# quick check correct number of rows
n_la <- 153
n_region <- 8
n_national <- 1
n_count <- (n_la + n_region + n_national)

if (nrow(sen_data) != n_count) stop("Number of rows is incorrect.")


# 3. Write the data to a CSV file. This can be uploaded to the database into [dbo].[_sen_percent], or checked for QA, or go to step 5.
write_csv(sen_data, file = "output/sen_percent.csv")

# 6. Write the table directly to the database
ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_sen_percent", sen_data, overwrite = TRUE)


##################
### SEN by age ###
##################

sen_ey_data <-
    read_csv(unz(
        "./data/special-educational-needs-in-england_2024-25.zip",
        "data/sen_age_sex_new_.csv"
    )) |>
   prep_sen_ey_age_area_download()


if (nrow(sen_ey_data) != n_count) stop("Number of rows is incorrect.")


# Write the data to a CSV file
write_csv(sen_ey_data, file = "output/sen_agegroup_percent.csv")

# Write the table directly to the database
dbWriteTable(ai_staging_db, "_sen_agegroup_percent", sen_ey_data, overwrite = TRUE)



# Update data sources table
publication_identifier = "pupils-with-special-educational-needs-and-or-disabilities"
card_title = "Special educational needs and/or disabilities (SEND)"
publication_name = "Special educational needs in England"
publisher = "Department for Education, Explore education statistics" 
publication_url = "https://explore-education-statistics.service.gov.uk/find-statistics/special-educational-needs-in-england/"
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication = 'Numbers and percentages of pupils receiving special educational needs (SEN) support from their school and with education, health and care plans. Categorised by age and school phase. <br>To understand how we calculated the values shown please refer to our <a class="govuk-link" href="__METHODOLOGY_URL__">methodology page</a>.'
geographies = "National, regional, local authority"

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, publication_date, update_date, description_of_publication, geographies)
