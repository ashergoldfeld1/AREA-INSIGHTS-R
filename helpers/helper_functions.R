library(odbc)

source("./helpers/constants.R")

get_population_data <- function() {
    #' Retrieve area populations data from the database.
    #' Returns a data frame with area populations.
    #'
    pop <-
    tbl(
        daisy_area_insights_staging,
        I("dbo._area_populations")
    ) |>
    collect()

    return(pop)
}