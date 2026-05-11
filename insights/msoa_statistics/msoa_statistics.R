#' This code creates statistics for each MSOA in England. 
#' 
#' List of statistics created:
#'  - Density of schools (school per km^2)
#'  - MSOA area (m^2)
#'  - Schools per child in the MSOA 
#'  - Childcare per child in the MSOA
#' 
#' Data sources:
#'  - msoa_agg: table from area_insights_staging on DAISQL1HQ
#'  - API_areapopulations: table from area_insights on DAISQL1HQ

source('helpers/constants.R')
source('helpers/helper_functions.R')
source('insights/insights_functions.R')

library(ggplot2)
library(sf)
library(units)
library(leaflet)

# Constants
WRITE_TO_DB <- TRUE

# Load data
msoa_agg <- tbl(
    daisy_area_insights_staging,
    in_schema(sql("dbo"), "_msoa_agg")
    ) |>
    collect()

API_areapopulations <- tbl(
    daisy_area_insights,
    in_schema(sql("dbo"), "API_areapopulations")
    ) |>
    collect()

# vector of columns to remove but keeps region code 
cols_to_remove <- colnames(msoa_agg)[-1]

# calculate
msoa_agg_with_flag <- msoa_statistics(msoa_agg, API_areapopulations) |>
    select(-all_of(cols_to_remove))


# Write the table directly to the database
if (WRITE_TO_DB) {
    dbWriteTable(daisy_area_insights_staging, "_msoa_page_statistics", 
        msoa_agg_with_flag, overwrite = TRUE)
}
# Plotting
msoa_agg_with_flag |>
    filter(idaci_score >=0) |>
    ggplot(aes(x = idaci_score, fill = idaci_score_flag)) +
        geom_histogram(binwidth = 1) +
        scale_fill_viridis_d() + theme_bw()


ggplot(st_drop_geometry(msoa_sf), aes(x = sqrt(schools_per_area))) +
    geom_histogram()

ggplot(st_drop_geometry(msoa_sf), aes(x = schools_per_child*10)) +
    geom_histogram()

ggplot(st_drop_geometry(msoa_sf), aes(x = childcare_per_child*10)) +
    geom_histogram()

ggplot(msoa_sf) +
    geom_sf(aes(fill = sqrt(schools_per_area)), colour = NA) +
    scale_fill_viridis_c(name = 'sqrt school per km^2')

ggplot(msoa_sf) +
    geom_sf(aes(fill = (childcare_per_child*10)), colour = NA) +
    scale_fill_viridis_c(name = 'Childcare per 10 children (0 - 4)')

ggplot(msoa_sf) +
    geom_sf(aes(fill = (schools_per_child*10)), colour = NA) +
    scale_fill_viridis_c(name = 'Schools per 10 children (0 - 4)')

head(st_drop_geometry(msoa_sf) |>
    select(MSOA21NM, MSOA21CD,
    schools_per_area,
    childcare_per_child,
    schools_per_child) |>
    arrange(desc(schools_per_child)),10)


ggplot(st_drop_geometry(msoa_sf), aes(x = area_km2, y = schools_per_child*10)) +
    geom_point()+
    geom_smooth(method = 'lm')


