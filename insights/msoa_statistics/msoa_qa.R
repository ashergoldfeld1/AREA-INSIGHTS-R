source('helpers/constants.R')
source('helpers/helper_functions.R')
source('./insights/insights_functions.R')
source('./helpers/qa_functions.R')

#' QA of MSOA_agg data, with values calculated in parralel.
#'  
#' Most of the script only needs to be ran once but there's a  section to
#' check individual MSOAs.That's where you can check individual msoa values.
#' Just run the section and inspect table in viewer to see if any differences in values.


# LOAD DATA ######

msoa_agg_with_statistics <- tbl(
    daisy_area_insights_staging,
    in_schema(sql("dbo"), "_msoa_agg_with_statistics")
    ) |>
    collect()

msoa_agg <- tbl(
    daisy_area_insights_staging,
    in_schema(sql("dbo"), "_msoa_agg")
    ) |>
    collect()

# download from https://geoportal.statistics.gov.uk/datasets/middle-layer-super-output-areas-december-2021-boundaries-ew-bgc-v3-2/
msoa_boundries <- read_csv("data/Middle_layer_Super_Output_Areas_December_2021_Boundaries_EW_BGC_V3_-1170596711832480347.csv")

msoa_pop <- read_csv('data/msoa-population-estimate.csv', skip = 5) |>
    select(mnemonic,
        age_0 = `Age 0`,
        age_1 = `Age 1`,
        age_2 = `Age 2`,
        age_3 = `Age 3`,
        age_4 = `Age 4`,
        age_5 = `Age 5`,
        age_6 = `Age 6`,
        age_7 = `Age 7`,
        age_8 = `Age 8`,
        age_9 = `Age 9`,
        age_10 = `Age 10`,
        age_11 = `Age 11`,
        age_12 = `Age 12`,
        age_13 = `Age 13`,
        age_14 = `Age 14`,
        age_15 = `Age 15`,
        age_16 = `Age 16`
    ) |>
    mutate(
        total_under_5 = age_0 + age_1 + age_2 + age_3 + age_4,
        total_5_to_16 = age_5 + age_6 + age_7 + age_8 + age_9 + age_10 + age_11 + age_12 + age_13 + 
            age_14 + age_15 + age_16,
        total_to_16 = age_0 + age_1 + age_2 + age_3 + age_4 + age_5 + age_6 + age_7 + age_8 + age_9 + 
            age_10 + age_11 + age_12 + age_13 + age_14 + age_15 + age_16
    )

msoa_agg_with_data <- msoa_agg |>
    left_join(msoa_boundries, by = c('region_code' = 'MSOA21CD')) |>
    left_join(msoa_pop, by = c('region_code' = 'mnemonic')) |>
    mutate(schools_per_area = all_schools/(`Shape__Area`/1000^2),
        area_m2 = `Shape__Area`,
        schools_per_child = all_schools/total_5_to_16,
        childcare_per_child = total_early_years_providers/total_under_5)

#### START OF QA ####################################

# Any Nulls
display_check_no_nulls_result(
    check_no_nulls(msoa_agg_with_statistics, colnames(msoa_agg_with_statistics))
)

# Any missing Areas
display_missing_area_codes(
    check_missing_area_codes(msoa_agg_with_statistics, "region_code","msoa")
)

# Check calc
msoa_choice <- 'INSERT MSOA code'

msoa_check <- bind_rows(
    msoa_agg_with_data |> filter(region_code == msoa_choice),
    msoa_agg_with_statistics |> filter(region_code == msoa_choice)
)

# Check percentiles - some not equal due to spread of data
msoa_agg_with_statistics |>
  pivot_longer(
    cols = c(
      all_schools_flag,
      total_early_years_providers_flag,
      idaci_score_flag,
      fsm_percent_flag,
      sen_support_percent_flag,
      ehc_plan_percent_flag,
      eal_percent_flag,
      schools_per_area_flag,
      area_m2_flag,
      schools_per_child_flag,
      childcare_per_child_flag
    ),
    names_to = "variable",
    values_to = "value"
  ) |>
  count(variable, value, name = "n")



