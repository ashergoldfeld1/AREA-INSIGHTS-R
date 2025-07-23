#' Follow links to the allocations download from this page
#' https://explore-education-statistics.service.gov.uk/data-tables/education-provision-children-under-5


# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '11 July 2025'


library(readODS)
library(dplyr)
use("janitor", "round_half_up")
library(odbc)
library(dbplyr)
library(readr)

ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

eypp_data <- read_csv(unz(
  "data/education-provision-children-under-5_2024.zip",
  "data/3_early_years_provision_disadvantaged_children_2018_2024.csv"
)) |>
  filter(
    time_period == "2024",
    geographic_level == "Local authority",
    age == "Total",
    year_group == "Total",
    basis_for_funding == "Total"
  ) |>
  select(
    code_urn = `new_la_code`,
    number_children
  ) |>
  mutate(
    across(number_children, as.numeric)
  ) |>
  mutate(code_urn = case_when(
    code_urn %in% c("E10000023") ~ "E06000065",
    code_urn %in% c("E10000027") ~ "E06000066",
    TRUE ~ code_urn
  ))

ey_pop <-
  tbl(
    ai_db,
    I("dbo._area_populations")
  ) |>
  collect()

eypp_data_join <-
  left_join(
    eypp_data,
    ey_pop,
    by = c("code_urn" = "area_code")
  ) |>
  mutate(
    percentage_pp = janitor::round_half_up(number_children / ey_population * 100, 5),
  ) |>
  select(
    code_urn,
    number_children,
    percentage_pp
  )

# Write the data out to a CSV file. This can be uploaded to the [area_insights_staging] database into [dbo].[_early_years_pupil_premium], or go to step 8.
write_csv(eypp_data_join, file = "output/early_years_pupil_premium.csv")

# write to database
dbWriteTable(ai_db, "_early_years_pupil_premium", eypp_data_join, overwrite = TRUE)



# Add to data sources card
publication_identifier="early_years_pupil_premium" 
card_title = "Pupil Premium Early Years" 
publication_name="Education provision: children under 5 years of age" 
publisher="Department for Education, Explore education statistics" 
publication_url="https://explore-education-statistics.service.gov.uk/find-statistics/funded-early-education-and-childcare/" 
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication="Numbers and percentages of early years pupils allocated pupil premium by local authority." 
geographies="Local authority" 

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, publication_date, update_date, description_of_publication, geographies)