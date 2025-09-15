#' Follow links to the allocations download from this page
#' https://www.gov.uk/government/collections/local-authorities-pre-16-schools-funding#pupil-premium

# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '24 June 2025'

library(readODS)

base::source("./qa_data_functions.r")

# set this option to prevent scientific notation, e.g. 100000 converts to 1e+05
base::options("scipen" = 10)

pp_data_download <-
    read_ods(
        "./data/pupil_premium_publications_Pupil_premium_allocations_for_2025_to_2026_-_June_25.ods",
        sheet = "Local_Authority",
        skip = 3
    ) |> 
    prep_pp_area_download()

# Write the data out to a CSV file. This can be uploaded to the [area_insights_staging] database into [dbo].[_pupil_premium], or go to step 8.
write_csv(pp_data_download, file = "output/pupil_premium.csv")

# write to database
ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")
dbWriteTable(ai_db, "_pupil_premium", pp_data_download, overwrite = TRUE)

# Update data sources table
publication_identifier="pupils-eligible-for-extra-funding-pupil-premium"
card_title = "Pupil premium"
publication_name="Pupil premium: allocations and conditions of grant 2025 to 2026" 
publisher="Education and Skills Funding Agency and Department for Education" 
publication_url="https://www.gov.uk/government/collections/local-authorities-pre-16-schools-funding#pupil-premium" 
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication="Numbers and percentages of pupils allocated pupil premium grants in the 2025 to 2026 financial year." 
geographies="Local authority" 

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, publication_date, update_date, description_of_publication, geographies)