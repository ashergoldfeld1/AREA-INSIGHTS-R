#' Insights functions 
#' 
#' Contents:
#'  * flag_numeric_columns
#'  * quintile_flag
#'  * msoa_statistics

#packages
library(dplyr)
library(tidyr)
library(stringr)
library(janitor)
library(DBI)
library(dbplyr)
library(sf)
library(units)

source("./helpers/helper_functions.R")
source("./helpers/constants.R")


flag_numeric_columns <- function(df, probs = c(0.2, 0.8), na.rm = TRUE,
    exceptions = NULL) {
    #' Adds flag columns for each numeric column
    #' 
    #' Arguements
    #'  - df: data frame of data to create flags
    #'  - probs: probs to generate quantiles for, default 20 and 80 percent
    #'  - exceptions: vector of col names not to be flagged, default is NULL
    #' 
    #' returns
    #'  - a data frame with flags
    out <- df

    for (col in names(df)) {
        if (is.numeric(df[[col]]) & !(col %in% exceptions)) {

        df[[col]] <- replace(df[[col]], df[[col]]==-999, NA)

        q <- quantile(df[[col]], probs = probs, na.rm = na.rm)

        out[[paste0(col, "_flag")]] <- ifelse(is.na(df[[col]]), -999,
            ifelse(df[[col]] <= q[1], -1,
                ifelse(df[[col]] >= q[2], 1, 0)))
        }
    }

    out
}

msoa_statistics <- function(msoa_agg, msoa_pop) {
    #' Calculates statistics for each MSOA in the msoa_agg table
    #' 
    #' Arguments
    #'  - msoa_agg: msoa aggregation table from area_insights_staging in daisy
    #'  - msoa_pop: msoa population table from area_insights in daisy
    #' 
    #' Returns
    #'  - a data frame containing statistics the original msoa_agg information plus
    #'    statistics for each msoa.

    msoa_pop <- msoa_pop |>
    filter(area_level == 'MSOA') |>
    select(area_code,
        age_0 = age_0_population,
        age_1 = age_1_population,
        age_2 = age_2_population,
        age_3 = age_3_population,
        age_4 = age_4_population,
        age_5 = age_5_population,
        age_6 = age_6_population,
        age_7 = age_7_population,
        age_8 = age_8_population,
        age_9 = age_9_population,
        age_10 = age_10_population,
        age_11 = age_11_population,
        age_12 = age_12_population,
        age_13 = age_13_population,
        age_14 = age_14_population,
        age_15 = age_15_population,
        age_16 = age_16_population
    ) |>
    mutate(
        total_under_5 = age_0 + age_1 + age_2 + age_3 + age_4,
        total_5_to_16 = age_5 + age_6 + age_7 + age_8 + age_9 + age_10 + age_11 + age_12 + age_13 + 
            age_14 + age_15 + age_16,
        total_to_16 = age_0 + age_1 + age_2 + age_3 + age_4 + age_5 + age_6 + age_7 + age_8 + age_9 + 
            age_10 + age_11 + age_12 + age_13 + age_14 + age_15 + age_16
    )
    
    # Create sf object
    msoa_sf <- geojsonsf::geojson_sf(msoa_agg$geometry) 
    msoa_sf <- msoa_sf |>
        left_join(msoa_agg |> select(-geometry), by = c('MSOA21CD' = 'region_code')) |>
        left_join(msoa_pop, by = c('MSOA21CD' = 'area_code')) |>
        mutate(schools_per_area = drop_units(all_schools/(st_area(msoa_sf$geometry)/1000^2)),
            area_m2 = drop_units(st_area(msoa_sf$geometry)),
            schools_per_child = all_schools/total_5_to_16,
            childcare_per_child = total_early_years_providers/total_under_5)

    msoa_agg <-msoa_agg |>
    left_join(
        st_drop_geometry(msoa_sf) |> 
        select(MSOA21CD,
            schools_per_area, 
            area_m2,
            schools_per_child,
            childcare_per_child)
        ,by = c('region_code' = 'MSOA21CD'))

    exceptions <- c("centre_lat", "centre_lon", 
        "childcare_without_domestic_premises",
        "childcare_on_domestic_premises",
        "childcare_on_non_domestic_premises",
        "primary_schools",
        "secondary_schools",
        "special_schools",
        "prus",
        "faith_schools",
        "non_faith_schools",
        "schools_in_a_mat",
        "schools_not_in_a_mat",
        "nursery_schools",
        "home_childcarer",
        "childminder")
    msoa_agg_with_flag <- flag_numeric_columns(msoa_agg, probs = c(0.1, 0.9), exceptions = exceptions)

    return(msoa_agg_with_flag)
}
