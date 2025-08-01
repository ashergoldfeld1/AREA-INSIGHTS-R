#' This code prepares the OS/MI from area send for upload to the Area Insights database.
#' Should eventually be taken from the area send datamart but this information isn't currently on there
#' 
#' Also updates the data sources table on AI staging with the publication date (line 10)
#' and update date (whenever it was ran)
#' Line 60 will need updating when the publication date is updated too

# Update this when theres a new publication
# needs to be in %d %B %Y aka DD month in words then YYYY
publication_date_str <- '27 June 2025'


# Load packages
library(readODS)

source("qa_data_functions.r")


# Load data
# download most recent ods file from https://www.gov.uk/government/collections/area-send-statistics
data_path <- "./data/Area_SEND_inspection_data_01_January_2023_to_31_December_2024.ods"
area_send_data <- read_ods(data_path, sheet = 'All_ASEND_Jan_2023_to_Dec_2024', skip = 4, 
        col_types = cols(
                   `Inspection start date` = col_date(format = "%d/%m/%Y"),
                   `Inspection publication date` = col_date(format = "%d/%m/%Y"))) |>
    prep_area_send_download()


# Write the data to a CSV file
write_csv(area_send_data, file = "output/area_send_data.csv")

# Write the table directly to the database
ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

#dbWriteTable(ai_staging_db, "_areasend", area_send_data, overwrite = TRUE)



# get data sources from staging database
daisy_area_insights_staging <- dbConnect(
    odbc::odbc(),
    "daisy",
    database = "area_insights_staging",
    driver = "ODBC Driver 17 for SQL Server"
)
data_sources <-
    tbl(
        daisy_area_insights_staging,
        in_schema(sql("dbo"), "_data_sources")
    ) |>
        collect() |>
    mutate(update_date = lubridate::force_tz(update_date, tzone = "Europe/London"))


# if the record already exists then update the update date and publication date (line 13)
# otherwise create the record
if (any(data_sources$publication_identifier == 'area_send')) {
  data_sources$update_date[data_sources$publication_identifier == 'area_send'] <- as.POSIXct(Sys.time(), tz = "Europe/London")
  data_sources$publication_date[data_sources$publication_identifier == 'area_send'] <- as.Date(publication_date_str, format = "%d %B %Y")
  data_sources$description_of_publication[data_sources$description_of_publication == 'area_send'] <- "Outcomes of Area SEND inspections up to 31 December 2024."
} else {
  new_row <- data.frame(
    publication_identifier = "area_send", 
    publication_name = "Area SEND inspections and outcomes in England",
    publisher = "Ofsted", 
    publication_url = "https://www.gov.uk/government/collections/area-send-statistics",
    publication_date = as.Date(publication_date_str, format = "%d %B %Y"),
    update_date = as.POSIXct(Sys.time(), tz = "Europe/London"),
    description_of_publication = "Outcomes of Area SEND inspections up to 31 December 2024.",
    geographies = "Local authority"
    )
  data_sources <- data_sources |> 
    add_row(new_row)
}


# write to data sources table
dbWriteTable(ai_staging_db, "_data_sources", data_sources, overwrite = TRUE)