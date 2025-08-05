#' https://get-information-schools.service.gov.uk/Guidance/LaNameCodes
#' Get the big spreadsheet of all ofsted etc codes from the AI sharepoint
#' https://ofsted365.sharepoint.com/:x:/r/sites/TM-AreaInsights/Shared%20Documents/General/Development%20(coding,%20data,%20Figma)/Data/LA%20name%20and%20code%20lookups/LA%20Lookup%20all%20codes.csv?d=wc522096f1b304d728ba16185a9efff5b&csf=1&web=1&e=P4kgne
#' Documents > General >  Development (coding, data, Figma) > Data > LA name and code lookups


library(readr)
library(odbc)
library(dbplyr)
library(dplyr)

la_codes_download <-
    read_csv(
        unz("./data/Results.zip", "EnglishLaNameCodes.csv")
    ) |>
    rename(
        "la_name" = "English local authority (LA) name",
        "dfe_code" = "Get Information about Schools (GIAS) local authority (LA) code",
        "ons_code" = "Office for National Statistics (ONS) local authority (LA) code (also known as Government Statistical Service (GSS) local authority (LA) code on GIAS)"
    )

# Join with a table we got from social care which includes other ofsted codes and url
other_codes <-
    read_csv("./data/LA name and code lookups.csv")

la_codes <- left_join(la_codes_download, other_codes, by = join_by(dfe_code, ons_code)) |>
    select(-correct_name)

# write to staging DB
ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_db, "_local_authority_codes_lookup", la_codes, overwrite = TRUE)
