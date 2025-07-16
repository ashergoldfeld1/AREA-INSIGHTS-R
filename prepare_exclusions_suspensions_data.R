# Load packages
library(dplyr)
library(readr)
library(stringr)
library(tidyr)
library(odbc)
library(DBI)
library(janitor)

# Read in the data.
excsusdat <- read_csv("data/exc_nat_region_la.csv") |>
  filter(
    education_phase != "Total",
    time_period == "202324"
  ) |>
  mutate(
    code_urn = case_when(
      geographic_level == "Local authority" ~ new_la_code,
      geographic_level == "Regional" ~ region_code,
      geographic_level == "National" ~ country_code
    ),
    perm_excl_rate = as.numeric(perm_excl_rate),
    susp_rate = as.numeric(susp_rate),
    one_plus_susp_rate = as.numeric(one_plus_susp_rate),
    perm_excl_rate = as.numeric(round_half_up(perm_excl_rate, 2)),
    susp_rate = as.numeric(round_half_up(susp_rate, 2)),
    one_plus_susp_rate = as.numeric(round_half_up(one_plus_susp_rate, 2)),
  ) |>
  select(
    code_urn,
    education_phase,
    perm_excl,
    perm_excl_rate,
    suspension,
    susp_rate,
    one_plus_susp,
    one_plus_susp_rate
  ) |>
  pivot_wider(
    names_from = "education_phase",
    values_from = c("perm_excl", "perm_excl_rate","suspension", "susp_rate", "one_plus_susp", "one_plus_susp_rate")
  ) |>
  mutate(
    `perm_excl_State-funded primary` = ifelse(!grepl("^[0-9.]+$", `perm_excl_State-funded primary`), -999, `perm_excl_State-funded primary`),
    `perm_excl_Special` = ifelse(!grepl("^[0-9.]+$", `perm_excl_Special`), -999, `perm_excl_Special`),
    `perm_excl_State-funded secondary` = ifelse(!grepl("^[0-9.]+$", `perm_excl_State-funded secondary`), -999, `perm_excl_State-funded secondary`),
    `perm_excl_rate_State-funded primary` = ifelse(!grepl("^[0-9.]+$", `perm_excl_rate_State-funded primary`), -999, `perm_excl_rate_State-funded primary`),
    `perm_excl_rate_Special` = ifelse(!grepl("^[0-9.]+$", `perm_excl_rate_Special`), -999, `perm_excl_rate_Special`),
    `perm_excl_rate_State-funded secondary` = ifelse(!grepl("^[0-9.]+$", `perm_excl_rate_State-funded secondary`), -999, `perm_excl_rate_State-funded secondary`),
    `suspension_State-funded primary` = ifelse(!grepl("^[0-9.]+$", `suspension_State-funded primary`), -999, `suspension_State-funded primary`),
    `suspension_Special` = ifelse(!grepl("^[0-9.]+$", `suspension_Special`), -999, `suspension_Special`),
    `suspension_State-funded secondary` = ifelse(!grepl("^[0-9.]+$", `suspension_State-funded secondary`), -999, `suspension_State-funded secondary`),
    `susp_rate_State-funded primary` = ifelse(!grepl("^[0-9.]+$", `susp_rate_State-funded primary`), -999, `susp_rate_State-funded primary`),
    `susp_rate_Special` = ifelse(!grepl("^[0-9.]+$", `susp_rate_Special`), -999, `susp_rate_Special`),
    `susp_rate_State-funded secondary` = ifelse(!grepl("^[0-9.]+$", `susp_rate_State-funded secondary`), -999, `susp_rate_State-funded secondary`),
    `one_plus_susp_State-funded primary` = ifelse(!grepl("^[0-9.]+$", `one_plus_susp_State-funded primary`), -999, `one_plus_susp_State-funded primary`),
    `one_plus_susp_Special` = ifelse(!grepl("^[0-9.]+$", `one_plus_susp_Special`), -999, `one_plus_susp_Special`),
    `one_plus_susp_State-funded secondary` = ifelse(!grepl("^[0-9.]+$", `one_plus_susp_State-funded secondary`), -999, `one_plus_susp_State-funded secondary`),
    `one_plus_susp_rate_State-funded primary` = ifelse(!grepl("^[0-9.]+$", `one_plus_susp_rate_State-funded primary`), -999, `one_plus_susp_rate_State-funded primary`),
    `one_plus_susp_rate_Special` = ifelse(!grepl("^[0-9.]+$", `one_plus_susp_rate_Special`), -999, `one_plus_susp_rate_Special`),
    `one_plus_susp_rate_State-funded secondary` = ifelse(!grepl("^[0-9.]+$", `one_plus_susp_rate_State-funded secondary`), -999, `one_plus_susp_rate_State-funded secondary`),
  ) |>
  select(
    code_urn,
    perm_excl_primary = `perm_excl_State-funded primary`,
    perm_excl_special = `perm_excl_Special`,
    perm_excl_secondary = `perm_excl_State-funded secondary`,
    perm_excl_rate_primary = `perm_excl_rate_State-funded primary`,
    perm_excl_rate_special = `perm_excl_rate_Special`,
    perm_excl_rate_secondary = `perm_excl_rate_State-funded secondary`,
    suspension_primary = `suspension_State-funded primary`,
    suspension_special = `suspension_Special`,
    suspension_secondary = `suspension_State-funded secondary`,
    suspension_rate_primary = `susp_rate_State-funded primary`,
    suspension_rate_special = `susp_rate_Special`,
    suspension_rate_secondary = `susp_rate_State-funded secondary`,
    one_plus_susp_primary = `one_plus_susp_State-funded primary`,
    one_plus_susp_special = `one_plus_susp_Special`,
    one_plus_susp_secondary = `one_plus_susp_State-funded secondary`,
    one_plus_susp_rate_primary = `one_plus_susp_rate_State-funded primary`,
    one_plus_susp_rate_special = `one_plus_susp_rate_Special`,
    one_plus_susp_rate_secondary = `one_plus_susp_rate_State-funded secondary`
  )


fsm <- read_csv("data/exc_characteristics.csv") |>
  filter(
    education_phase != "Total",
    time_period == "202324",
    characteristic == "FSM - Eligible"
  ) |>
  mutate(
    code_urn = case_when(
      geographic_level == "Local authority" ~ new_la_code,
      geographic_level == "Regional" ~ region_code,
      geographic_level == "National" ~ country_code,
    ),
    perm_excl_rate = as.numeric(perm_excl_rate),
    perm_excl_rate = round_half_up(perm_excl_rate, 2),
    susp_rate = as.numeric(susp_rate),
    susp_rate = round_half_up(susp_rate, 2),
    one_plus_susp_rate = as.numeric(one_plus_susp_rate),
    one_plus_susp_rate = round_half_up(one_plus_susp_rate, 2)
  ) |>
  select(
    code_urn,
    education_phase,
    perm_excl,
    perm_excl_rate,
    suspension,
    susp_rate,
    one_plus_susp,
    one_plus_susp_rate
  ) |>
  pivot_wider(
    names_from = "education_phase",
    values_from = c("perm_excl", "perm_excl_rate","suspension", "susp_rate", "one_plus_susp", "one_plus_susp_rate")
  ) |>
  mutate(
    `perm_excl_State-funded primary` = ifelse(!grepl("^[0-9.]+$", `perm_excl_State-funded primary`), -999, `perm_excl_State-funded primary`),
    `perm_excl_State-funded special` = ifelse(!grepl("^[0-9.]+$", `perm_excl_State-funded special`), -999, `perm_excl_State-funded special`),
    `perm_excl_State-funded secondary` = ifelse(!grepl("^[0-9.]+$", `perm_excl_State-funded secondary`), -999, `perm_excl_State-funded secondary`),
    `perm_excl_rate_State-funded primary` = ifelse(!grepl("^[0-9.]+$", `perm_excl_rate_State-funded primary`), -999, `perm_excl_rate_State-funded primary`),
    `perm_excl_rate_State-funded special` = ifelse(!grepl("^[0-9.]+$", `perm_excl_rate_State-funded special`), -999, `perm_excl_rate_State-funded special`),
    `perm_excl_rate_State-funded secondary` = ifelse(!grepl("^[0-9.]+$", `perm_excl_rate_State-funded secondary`), -999, `perm_excl_rate_State-funded secondary`),
    `suspension_State-funded primary` = ifelse(!grepl("^[0-9.]+$", `suspension_State-funded primary`), -999, `suspension_State-funded primary`),
    `suspension_State-funded special` = ifelse(!grepl("^[0-9.]+$", `suspension_State-funded special`), -999, `suspension_State-funded special`),
    `suspension_State-funded secondary` = ifelse(!grepl("^[0-9.]+$", `suspension_State-funded secondary`), -999, `suspension_State-funded secondary`),
    `susp_rate_State-funded primary` = ifelse(!grepl("^[0-9.]+$", `susp_rate_State-funded primary`), -999, `susp_rate_State-funded primary`),
    `susp_rate_State-funded special` = ifelse(!grepl("^[0-9.]+$", `susp_rate_State-funded special`), -999, `susp_rate_State-funded special`),
    `susp_rate_State-funded secondary` = ifelse(!grepl("^[0-9.]+$", `susp_rate_State-funded secondary`), -999, `susp_rate_State-funded secondary`),
    `one_plus_susp_State-funded primary` = ifelse(!grepl("^[0-9.]+$", `one_plus_susp_State-funded primary`), -999, `one_plus_susp_State-funded primary`),
    `one_plus_susp_State-funded special` = ifelse(!grepl("^[0-9.]+$", `one_plus_susp_State-funded special`), -999, `one_plus_susp_State-funded special`),
    `one_plus_susp_State-funded secondary` = ifelse(!grepl("^[0-9.]+$", `one_plus_susp_State-funded secondary`), -999, `one_plus_susp_State-funded secondary`),
    `one_plus_susp_rate_State-funded primary` = ifelse(!grepl("^[0-9.]+$", `one_plus_susp_rate_State-funded primary`), -999, `one_plus_susp_rate_State-funded primary`),
    `one_plus_susp_rate_State-funded special` = ifelse(!grepl("^[0-9.]+$", `one_plus_susp_rate_State-funded special`), -999, `one_plus_susp_rate_State-funded special`),
    `one_plus_susp_rate_State-funded secondary` = ifelse(!grepl("^[0-9.]+$", `one_plus_susp_rate_State-funded secondary`), -999, `one_plus_susp_rate_State-funded secondary`),
  ) |>
  select(
    code_urn,
    perm_excl_primary = `perm_excl_State-funded primary`,
    perm_excl_special = `perm_excl_State-funded special`,
    perm_excl_secondary = `perm_excl_State-funded secondary`,
    perm_excl_rate_primary = `perm_excl_rate_State-funded primary`,
    perm_excl_rate_special = `perm_excl_rate_State-funded special`,
    perm_excl_rate_secondary = `perm_excl_rate_State-funded secondary`,
    suspension_primary = `suspension_State-funded primary`,
    suspension_special = `suspension_State-funded special`,
    suspension_secondary = `suspension_State-funded secondary`,
    suspension_rate_primary = `susp_rate_State-funded primary`,
    suspension_rate_special = `susp_rate_State-funded special`,
    suspension_rate_secondary = `susp_rate_State-funded secondary`,
    one_plus_susp_primary = `one_plus_susp_State-funded primary`,
    one_plus_susp_special = `one_plus_susp_State-funded special`,
    one_plus_susp_secondary = `one_plus_susp_State-funded secondary`,
    one_plus_susp_rate_primary = `one_plus_susp_rate_State-funded primary`,
    one_plus_susp_rate_special = `one_plus_susp_rate_State-funded special`,
    one_plus_susp_rate_secondary = `one_plus_susp_rate_State-funded secondary`
  ) |>
  rename_with(.fn = ~ paste0("fsm_", .x), .cols = -code_urn)

send <- read_csv("data/exc_characteristics.csv") |>
  filter(
    education_phase != "Total",
    time_period == "202324",
    characteristic %in% c(
      "SEN support",
      "EHC plan"
    )
  ) |>
  mutate(
    code_urn = case_when(
      geographic_level == "Local authority" ~ new_la_code,
      geographic_level == "Regional" ~ region_code,
      geographic_level == "National" ~ country_code
    ),
    characteristic = "SEN provision - combined"
  ) |>
  group_by(code_urn, education_phase, characteristic) |>
  summarise(
    headcount = sum(headcount, na.rm=TRUE),
    perm_excl = sum(perm_excl, na.rm = TRUE),
    suspension = sum(suspension, na.rm = TRUE),
    one_plus_susp = sum(one_plus_susp, na.rm = TRUE),
    .groups = "drop"
  ) |>
  mutate(
    perm_excl_rate = (perm_excl/headcount)*100,
    susp_rate = (suspension/headcount)*100,
    one_plus_susp_rate = (one_plus_susp/headcount)*100,
    perm_excl_rate = as.numeric(round_half_up(perm_excl_rate, 2)),
    susp_rate = as.numeric(round_half_up(susp_rate, 2)),
    one_plus_susp_rate = as.numeric(round_half_up(one_plus_susp_rate, 2))
  ) |>
  pivot_wider(
    names_from = "education_phase", "code_urn",
    values_from = c("perm_excl", "perm_excl_rate", "suspension", "susp_rate", "one_plus_susp", "one_plus_susp_rate")
  ) |>
  mutate(
    `perm_excl_State-funded primary` = ifelse(!grepl("^[0-9.]+$", `perm_excl_State-funded primary`), -999, `perm_excl_State-funded primary`),
    `perm_excl_State-funded special` = ifelse(!grepl("^[0-9.]+$", `perm_excl_State-funded special`), -999, `perm_excl_State-funded special`),
    `perm_excl_State-funded secondary` = ifelse(!grepl("^[0-9.]+$", `perm_excl_State-funded secondary`), -999, `perm_excl_State-funded secondary`),
    `perm_excl_rate_State-funded primary` = ifelse(!grepl("^[0-9.]+$", `perm_excl_rate_State-funded primary`), -999, `perm_excl_rate_State-funded primary`),
    `perm_excl_rate_State-funded special` = ifelse(!grepl("^[0-9.]+$", `perm_excl_rate_State-funded special`), -999, `perm_excl_rate_State-funded special`),
    `perm_excl_rate_State-funded secondary` = ifelse(!grepl("^[0-9.]+$", `perm_excl_rate_State-funded secondary`), -999, `perm_excl_rate_State-funded secondary`),
    `suspension_State-funded primary` = ifelse(!grepl("^[0-9.]+$", `suspension_State-funded primary`), -999, `suspension_State-funded primary`),
    `suspension_State-funded special` = ifelse(!grepl("^[0-9.]+$", `suspension_State-funded special`), -999, `suspension_State-funded special`),
    `suspension_State-funded secondary` = ifelse(!grepl("^[0-9.]+$", `suspension_State-funded secondary`), -999, `suspension_State-funded secondary`),
    `susp_rate_State-funded primary` = ifelse(!grepl("^[0-9.]+$", `susp_rate_State-funded primary`), -999, `susp_rate_State-funded primary`),
    `susp_rate_State-funded special` = ifelse(!grepl("^[0-9.]+$", `susp_rate_State-funded special`), -999, `susp_rate_State-funded special`),
    `susp_rate_State-funded secondary` = ifelse(!grepl("^[0-9.]+$", `susp_rate_State-funded secondary`), -999, `susp_rate_State-funded secondary`),
    `one_plus_susp_State-funded primary` = ifelse(!grepl("^[0-9.]+$", `one_plus_susp_State-funded primary`), -999, `one_plus_susp_State-funded primary`),
    `one_plus_susp_State-funded special` = ifelse(!grepl("^[0-9.]+$", `one_plus_susp_State-funded special`), -999, `one_plus_susp_State-funded special`),
    `one_plus_susp_State-funded secondary` = ifelse(!grepl("^[0-9.]+$", `one_plus_susp_State-funded secondary`), -999, `one_plus_susp_State-funded secondary`),
    `one_plus_susp_rate_State-funded primary` = ifelse(!grepl("^[0-9.]+$", `one_plus_susp_rate_State-funded primary`), -999, `one_plus_susp_rate_State-funded primary`),
    `one_plus_susp_rate_State-funded special` = ifelse(!grepl("^[0-9.]+$", `one_plus_susp_rate_State-funded special`), -999, `one_plus_susp_rate_State-funded special`),
    `one_plus_susp_rate_State-funded secondary` = ifelse(!grepl("^[0-9.]+$", `one_plus_susp_rate_State-funded secondary`), -999, `one_plus_susp_rate_State-funded secondary`),
  ) |>
  select(
    code_urn,
    perm_excl_primary = `perm_excl_State-funded primary`,
    perm_excl_special = `perm_excl_State-funded special`,
    perm_excl_secondary = `perm_excl_State-funded secondary`,
    perm_excl_rate_primary = `perm_excl_rate_State-funded primary`,
    perm_excl_rate_special = `perm_excl_rate_State-funded special`,
    perm_excl_rate_secondary = `perm_excl_rate_State-funded secondary`,
    suspension_primary = `suspension_State-funded primary`,
    suspension_special = `suspension_State-funded special`,
    suspension_secondary = `suspension_State-funded secondary`,
    suspension_rate_primary = `susp_rate_State-funded primary`,
    suspension_rate_special = `susp_rate_State-funded special`,
    suspension_rate_secondary = `susp_rate_State-funded secondary`,
    one_plus_susp_primary = `one_plus_susp_State-funded primary`,
    one_plus_susp_special = `one_plus_susp_State-funded special`,
    one_plus_susp_secondary = `one_plus_susp_State-funded secondary`,
    one_plus_susp_rate_primary = `one_plus_susp_rate_State-funded primary`,
    one_plus_susp_rate_special = `one_plus_susp_rate_State-funded special`,
    one_plus_susp_rate_secondary = `one_plus_susp_rate_State-funded secondary`
  ) |>
  rename_with(.fn = ~ paste0("send_", .x), .cols = -code_urn)

exc_sus_total <- cbind(excsusdat, fsm, send)
exc_sus_total <- exc_sus_total[, !duplicated(colnames(exc_sus_total))]


write_excel_csv(exc_sus_total, file = "output/exc_sus_total.csv")

# 7. Write the table to the database.

# Must set up and ODBC connection to 'daisy' server.
ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_exclusions_suspensions", exc_sus_total, overwrite = TRUE)

