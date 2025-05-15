#' Follow links to the allocations download from this page
#' https://www.gov.uk/government/collections/local-authorities-pre-16-schools-funding#pupil-premium

library(readODS)
library(dplyr)
use("janitor", "round_half_up")
library(odbc)
library(dbplyr)

ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights")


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
    )

pp_data <-
    pp_data_download |>
    select(
        code_urn = `Local Authority Code`,
        la_name = `Local Authority Name`,
        n_pupils = `Number of pupils on roll`,
        pp_eligible = `Total pupils eligible for the Pupil Premium`
    ) |>
    mutate(
        across(n_pupils:pp_eligible, as.numeric),
        pp_percent = janitor::round_half_up(pp_eligible / n_pupils * 100, 5),
        code_urn = case_when(
            la_name == "ENGLAND" ~ "E92000001",
            TRUE ~ as.character(code_urn)
        )
    ) |>
    filter(
        !is.na(code_urn),
        code_urn != "N/A"
    )

la_codes <-
    tbl(
        ai_db,
        I("dbo._local_authority_codes_lookup")
    ) |>
    collect() |>
    mutate(
        dfe_code = as.character(dfe_code)
    )

pp_data_join <-
    left_join(
        pp_data,
        la_codes,
        by = c("code_urn" = "dfe_code")
    ) |>
    mutate(
        ons_code = case_when(
            is.na(ons_code) ~ code_urn,
            TRUE ~ ons_code
        ),
        # use -999 to indicate suppression due to small numbers
        pp_eligible = case_when(
            is.na(pp_eligible) ~ -999,
            TRUE ~ pp_eligible
        ),
        pp_percent = case_when(
            is.na(pp_percent) ~ -999,
            TRUE ~ pp_percent
        ),
    ) |>
    select(
        code_urn = ons_code,
        la_name = la_name.x,
        n_pupils, pp_eligible, pp_percent
    )

# Write the data out to a CSV file. This can be uploaded to the [area_insights] database into [dbo].[_pupil_premium], or go to step 8.
write_csv(pp_data_join, file = "output/pupil_premium.csv")

# write to database
dbWriteTable(ai_db, "_pupil_premium", pp_data_join, overwrite = TRUE)
