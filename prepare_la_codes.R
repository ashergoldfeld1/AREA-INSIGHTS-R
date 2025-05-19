#' https://get-information-schools.service.gov.uk/Guidance/LaNameCodes

library(readr)
library(odbc)
library(dbplyr)

la_codes_download <-
    read_csv(
        unz("./data/Results.zip", "EnglishLaNameCodes.csv")
    ) |>
    rename(
        "la_name" = "English local authority (LA) name",
        "dfe_code" = "Get Information about Schools (GIAS) local authority (LA) code",
        "ons_code" = "Office for National Statistics (ONS) local authority (LA) code (also known as Government Statistical Service (GSS) local authority (LA) code on GIAS)"
    )

# write to staging DB
ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_db, "_local_authority_codes_lookup", la_codes_download, overwrite = TRUE)
