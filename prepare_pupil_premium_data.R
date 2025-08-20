#' Follow links to the allocations download from this page
#' https://www.gov.uk/government/collections/local-authorities-pre-16-schools-funding#pupil-premium

# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '27 March 2025'

library(readODS)
library(dplyr)
use("janitor", "round_half_up")
library(odbc)
library(dbplyr)
library(tidyr)
library(readr)

ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

base::source("./qa_data_functions.r")

# set this option to prevent scientific notation, e.g. 100000 converts to 1e+05
base::options("scipen" = 10)

pp_data_download <-
    readODS::read_ods(
        "./data/Pupil_Premium_2025_to_2026_indicative_allocations__March_2025_.ods",
        sheet = "Local_Authority",
        skip = 3
    ) |>
    dplyr::rename(
        "Primary pupils deprivation allocation (£)" = "Pupil Premium Allocation (£)...7",
        "Secondary pupils deprivation allocation (£)" = "Pupil Premium Allocation (£)...11",
        "Service child allocation (£)" = "Pupil Premium Allocation (£)...13",
        "Post-LAC allocation (£)" = "Pupil Premium Allocation (£)...15",
        "PP plus for Looked after children allocation (£)" = "Pupil Premium Allocation (£)...17"
    ) |> 
    prep_pp_area_download()

# Write the data out to a CSV file. This can be uploaded to the [area_insights_staging] database into [dbo].[_pupil_premium], or go to step 8.
write_csv(pp_data_download, file = "output/pupil_premium.csv")

# write to database
dbWriteTable(ai_db, "_pupil_premium", pp_data_download, overwrite = TRUE)

# Update data sources table
publication_identifier="pupils-eligible-for-extra-funding-pupil-premium"
card_title = "Pupil Premium"
publication_name="Pupil premium: allocations and conditions of grant 2025 to 2026" 
publisher="GOV.UK, Local authorities: pre-16 schools funding Education and Skills Funding Agency, Department for Education" 
publication_url="https://www.gov.uk/government/collections/local-authorities-pre-16-schools-funding#pupil-premium" 
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication="Numbers and percentages of pupils allocated pupil premium grants in the 2025 to 2026 financial year." 
geographies="Local authority" 

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, publication_date, update_date, description_of_publication, geographies)