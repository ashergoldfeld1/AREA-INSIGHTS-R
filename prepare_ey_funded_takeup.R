# This code prepares a data file of EY data for the number of funded places and take up for upload to the Area Insights database.
# Data from 
# https://explore-education-statistics.service.gov.uk/find-statistics/education-provision-children-under-5

# Update this when theres a new publication
# needs to be in the format %d %B %Y aka DD month in words then YYYY
publication_date_str <- '11 July 2024'

library(readr)
library(dplyr)
library(stringr)
library(janitor)
library(odbc)
library(dbplyr)

base::source("./qa_data_functions.r")

# url for the data from GOV.UK 
data_url <- "https://explore-education-statistics.service.gov.uk/data-catalogue/data-set/43f1e8f7-e4d5-430c-b66a-76fae32532ad/csv"

# Read the data.
ey_funded_takeup_data <-
    read_csv(
        data_url,
        col_types = list(
          number_children = col_integer(),
          number_eligible_children = col_integer(),
          percentage_eligible_children = col_number()
        )
    ) |>
    filter(
        time_period == 2024,
        age %in% c("2-year-olds","3-year-olds", "4-year-olds"),
        !(geographic_level == "Regional" & region_name %in% c("Inner London", "Outer London")) # filter out the inner and outer london regions
    ) |>
    mutate(
      code_urn = case_when(
        geographic_level == "Local authority" ~ new_la_code,
        geographic_level == "Regional" ~ region_code,
        geographic_level == "National" ~ country_code,
      ),
      code_urn = case_when(
        code_urn %in% c("E12000003", "E12000001") ~ "E12000099", 
        code_urn %in% c("E10000023") ~ "E06000065",
        code_urn %in% c("E10000027") ~ "E06000066",
        TRUE ~ code_urn
      )
    ) |>
    group_by(code_urn, age) |>
    summarise(across(c(number_children, number_eligible_children),sum),
            .groups = 'drop') |>
    mutate(
        takeup_percent = round((number_children / number_eligible_children)*100,2)
    ) %>% 
    select(
      code_urn, age, takeup_number = number_children, funded_number = number_eligible_children, takeup_percent
    ) |>
    filter(!code_urn %in% c("E12000003", "E12000001"))


# get populations data from staging database
daisy_area_insights_staging <- dbConnect(
    odbc::odbc(),
    "daisy",
    database = "area_insights_staging",
    driver = "ODBC Driver 17 for SQL Server"
)

ey_populations_data <-
    tbl(
        daisy_area_insights_staging,
        in_schema(sql("dbo"), "_area_populations")
    ) |>
        collect() %>% 
    select(
      area_code, age_1_population, age_2_population, age_3_population, age_4_population
    ) 

# join ey places data with population data
ey_funded_takeup_data_joined <- left_join(
    ey_funded_takeup_data,
    ey_populations_data,
    by = c("code_urn" = "area_code")
    ) 


# calculate the column of the funded percentage 
# number funded / population * 100
final_df <- ey_funded_takeup_data_joined %>%
    mutate(
        funded_percent = ifelse(age == "2-year-olds",
            yes = round((funded_number / age_2_population) * 100,2),
            no = ifelse(age == "3-year-olds",
                yes = round((funded_number / age_3_population) * 100,2),
                no = ifelse(age == "4-year-olds",
                    yes = round((funded_number / age_4_population) * 100,2),
                    no = NA
                    )))
) %>% 
    select(
      code_urn, age, takeup_number, funded_number, takeup_percent, funded_percent
    ) 


# quick check correct number of rows
n_la <- 153
n_region <- 8
n_national <- 1
n_count <- (n_la + n_region + n_national)*3

if (nrow(final_df) != n_count) stop("Number of rows is incorrect.")



# Write the data to a CSV file
write_csv(final_df, file = "output/ey_funded_takeup.csv")

# Write the table directly to the database
ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_db, "_ey_funded_takeup", final_df, overwrite = TRUE)

# Update data sources table
publication_identifier="early-years-registered-takeup"
card_title = "Early years registered and take-up rates"
publication_name="Education provision: children under 5 years of age" 
publisher="Department for Education, Explore education statistics" 
publication_url="https://explore-education-statistics.service.gov.uk/find-statistics/education-provision-children-under-5" 
publication_date = as.Date(publication_date_str, format = "%d %B %Y")
update_date = as.POSIXct(Sys.time(), tz = "Europe/London")
description_of_publication="Number and percentage of eligible children registered for government-funded early years provision by age." 
geographies="National, regional, local authority" 

data_sources_update(publication_identifier, card_title, publication_name, publisher, publication_url, publication_date, update_date, description_of_publication, geographies)
