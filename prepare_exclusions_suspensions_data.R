# Load packages
library(dplyr)
library(readr)
library(stringr)
library(tidyr)
library(odbc)
library(DBI)
library(janitor)

# Read in the data.
excsusdat <- read_csv("data/exc_nat_region_la_fy.csv") |>
  filter(
    school_type != "Total",
    time_period == "202223"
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
    one_plus_susp_rate = as.numeric(round_half_up(one_plus_susp_rate, 2))
  ) |>
  select(
    code_urn,
    school_type,
    perm_excl,
    perm_excl_rate,
    suspension,
    susp_rate,
    one_plus_susp,
    one_plus_susp_rate
  ) |>
  pivot_wider(
    names_from = "school_type",
    values_from = c("perm_excl", "perm_excl_rate","suspension", "susp_rate", "one_plus_susp", "one_plus_susp_rate")
  )


fsm <- read_csv("data/exc_characteristics_fy.csv") |>
  filter(
    school_type != "Total",
    time_period == "202223",
    characteristic == "FSM - Eligible"
  ) |>
  mutate(
    code_urn = case_when(
      geographic_level == "Local authority" ~ new_la_code,
      geographic_level == "Regional" ~ region_code,
      geographic_level == "National" ~ country_code,
    ),
    # perm_excl_rate = as.numeric(round_half_up(perm_excl_rate, 2)),
    # susp_rate = as.numeric(round_half_up(susp_rate, 2)),
    # one_plus_susp_rate = as.numeric(round_half_up(one_plus_susp_rate, 2))
  ) |>
  select(
    code_urn,
    school_type,
    perm_excl,
    perm_excl_rate,
    suspension,
    susp_rate,
    one_plus_susp,
    one_plus_susp_rate
  ) |>
  pivot_wider(
    names_from = "school_type",
    values_from = c("perm_excl", "perm_excl_rate","suspension", "susp_rate", "one_plus_susp", "one_plus_susp_rate")
  ) |>
  rename_with(.fn = ~ paste0("fsm_", .x), .cols = -code_urn)

send <- read_csv("data/exc_characteristics_fy.csv") |>
  filter(
    school_type != "Total",
    time_period == "202223",
    characteristic %in% c(
      "SEN provision - SEN with an EHC plan",
      "SEN provision - SEN without an EHC plan/SEN support"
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
  group_by(code_urn, school_type, characteristic) |>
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
    names_from = "school_type", "code_urn",
    values_from = c("perm_excl", "perm_excl_rate", "suspension", "susp_rate", "one_plus_susp", "one_plus_susp_rate")
  ) |>
  rename_with(.fn = ~ paste0("send_", .x), .cols = -code_urn)

exc_sus_total <- cbind(excsusdat, fsm, send)
exc_sus_total <- exc_sus_total[, !duplicated(colnames(exc_sus_total))]


write_excel_csv(exc_sus_total, file = "output/exc_sus_total.csv")

# 7. Write the table to the database.

# Must set up and ODBC connection to 'daisy' server.
ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_exc_sus_total", exc_sus_total, overwrite = TRUE)

