#' Data preparation and QA functions.
#'
#' Contents
#'
#' * prep_area_populations_download
#' * prep_area_send_download
#' * prep_idaci_score_download
#' * prep_health_index_download
#' * prep_eal_download
#' * prep_fsm_area_download
#' * prep_schools_context
#' * prep_provider_inspections_outcomes
#' * prep_fsm_school_download
#' * prep_ey_pp_area_download
#' * prep_ey_funded_takeup_download
#' * prep_pp_area_download
#' * prep_pp_area_download
#' * prep_sen_area_download
#' * prep_sen_ey_age_area_download
#' * prep_ehcp_agegroup_area_download
#' * prep_lookedafter_area_download
#' * prep_lookedafter_agegroup_download
#' * prep_ey_obesity_download
#' * prep_ilacs_outcomes
#' * prep_ey_oral_download
#' * prep_attendance_weekly
#' * prep_attendance_sen
#' * prep_fsm_sen_attendance
#' * attainment_filter_columns
#' * arrange_key_stage_2_data
#' * arrange_multiplication_tables_data
#' * arrange_phonics_data
#' * arrange_key_stage_4_data
#' * prep_cross_border_movement_data
#' * prep_exclusions_suspensions_data 
#' * data_sources_update - needs to move to helper functions
#' * prep_jtai_data
#' * prep_fes_neet_download
#' * prep_fes_destinations_download
#' * prep_la_geometry_download
#' * prep_ehe_data_download
#' * combine_yorkshire_NE_regions - needs to move to helper functions
#' * prep_msoa_geometry

# packages
library(dplyr)
library(readr)
library(tidyr)
library(stringr)
library(janitor)
library(DBI)
library(dbplyr)
library(sf)

source("./helpers/helper_functions.R")
source("./helpers/constants.R")

get_la_name_ons_codes <- function() {
    #' Connects to the staging database and retrieves the LA name and ONS code lookup table.
    #' 
    #' Returns:
    #'  A data.frame with the LA names and ONS codes.
    #' 
    daisy_area_insights_staging <- dbConnect(
        odbc::odbc(),
        "daisy",
        database = "area_insights_staging",
        driver = "ODBC Driver 17 for SQL Server"
    )

    lookup_data <-
        tbl(
            daisy_area_insights_staging,
            in_schema(sql("dbo"), "_common_la_names_ons_codes")
        ) |>
            collect()

    return(lookup_data)
}


prep_la_codes_download <- function(la_codes_data, other_codes_data) {
    #' Extracts and filters the LA codes data from the DfE file
    #' It selects relevant columns and renames them.
    #' Then it joins with other codes data to get additional Ofsted codes.
    #'
    #' Args:
    #'   la_codes_data: (data.frame) the data from ons file.
    #'   other_codes_data: (data.frame) the data from other codes file.
    #'
    #' Returns:
    #'   A data.frame with the area codes, names, and other Ofsted codes.
    #' 
    la_codes_data <- la_codes_data |>
        rename(
        "la_name" = "English local authority (LA) name",
        "dfe_code" = "Get Information about Schools (GIAS) local authority (LA) code",
        "ons_code" = "Office for National Statistics (ONS) local authority (LA) code (also known as Government Statistical Service (GSS) local authority (LA) code on GIAS)"
    )

    la_codes <- left_join(la_codes_data, other_codes_data, by = join_by(dfe_code, ons_code)) |>
        select(-correct_name) |>
        filter(ofsted_region %in% c("East Midlands",
            "East of England",
            "London",
            "North East, Yorkshire and The Humber",
            "North West",
            "South East",
            "South West",
            "West Midlands")) |>
        mutate_all(~replace(., is.na(.), -999))
        
    if(nrow(la_codes) != LA_COUNT) stop("Not all LAs present, check data")
        
    return(la_codes)
}


prep_area_populations_download <- function(msoa_population, la_population) {
    #' Extracts and filters the ONS population data
    #' It sums 0-5 for ey_population
    #' 5-11 for primary_population
    #' 12 to 16 for secondary_population
    #' 0 to 18 for young_population
    #' It groups NEYH
    #'
    #' Args:
    #'   msoa_population: (data.frame) the data from ons file.
    #'   la_population: (data.frame) the data from ons file.
    #'
    #' Returns:
    #'   A data.frame with the area codes, ages (0 to 18), and age groups 
    #' 
    msoa_population <- msoa_population |>
        filter(str_detect(mnemonic, "^E")) |>
        mutate(
            `2021 super output area - middle layer` = paste0("msoa2021:", `2021 super output area - middle layer`)
        ) |>
        rename(
            Area = `2021 super output area - middle layer`
        )
    
    # Check NA
    if (any(is.na(msoa_population))) warning("Some records have NA values.") 

   la_population <- la_population |>
        filter(str_detect(mnemonic, "^E"))
    
    # Check NA
    if (any(is.na(la_population))) warning("Some records have NA values.")

    # Combine the two data frames by rows
    population <- rbind(la_population, msoa_population) 

    # 3. Calculate population of ages 18 and under
    young_population <-
    population |>
    mutate(
        area_level = case_when(
          str_detect(Area, "^msoa") ~ "MSOA",
          str_detect(Area, "^lacu") ~ "UTLA",
          str_detect(Area, "^gor") ~ "RGN",
          str_detect(Area, "^country") ~ "CTRY"
        ),
        ey_population = rowSums(across(c("Age 0", "Age 1", "Age 2", "Age 3", "Age 4", "Age 5"), ~ as.integer(.))),
        young_population = rowSums(across(c("Age 0", "Age 1", "Age 2", "Age 3", "Age 4", "Age 5","Age 6", "Age 7", "Age 8", "Age 9", "Age 10", "Age 11","Age 12", "Age 13", "Age 14", "Age 15", "Age 16", "Age 17", "Age 18"), ~ as.integer(.))),
        primary_population = rowSums(across(c("Age 5", "Age 6", "Age 7", "Age 8", "Age 9", "Age 10", "Age 11"), ~ as.integer(.))), # summing 5-11
        secondary_population = rowSums(across(c("Age 12", "Age 13", "Age 14", "Age 15", "Age 16"), ~ as.integer(.))), # summing 12-16
        over_25_population = rowSums(across(c("Aged 25 to 49", "Aged 50 to 64", "Aged 65+"), ~ as.integer(.))), # summing 25+
        `age_16_17_population` = rowSums(across(c("Age 16", "Age 17"), ~ as.integer(.))), # summing 16-17
        `age_16_18_population` = rowSums(across(c("Age 16", "Age 17", "Age 18"), ~ as.integer(.))), # summing 16-18
        `age_19_21_population` = rowSums(across(c("Age 19", "Age 20", "Age 21"), ~ as.integer(.))), # summing 19-21 
        `age_22_24_population` = rowSums(across(c("Age 22", "Age 23", "Age 24"), ~ as.integer(.))), # summing 21-24
        mnemonic = case_when(
          mnemonic %in% c("E12000001", "E12000003") ~ "E12000099",
          TRUE ~ mnemonic
        ),
        `All Ages` = as.integer(`All Ages`),
        across(starts_with("Age "), as.integer)
    ) |>
    select(
        area_level,
        area_code = mnemonic,
        total_population = `All Ages`,
        age_0_population = `Age 0`,
        age_1_population = `Age 1`,
        age_2_population = `Age 2`,
        age_3_population = `Age 3`,
        age_4_population = `Age 4`,
        age_5_population = `Age 5`,
        age_6_population = `Age 6`,
        age_7_population = `Age 7`,
        age_8_population = `Age 8`,
        age_9_population = `Age 9`,
        age_10_population = `Age 10`,
        age_11_population = `Age 11`,
        age_12_population = `Age 12`,
        age_13_population = `Age 13`,
        age_14_population = `Age 14`,
        age_15_population = `Age 15`,
        age_16_population = `Age 16`,
        age_17_population = `Age 17`,
        age_18_population = `Age 18`,
        age_19_population = `Age 19`,
        age_20_population = `Age 20`,
        age_21_population = `Age 21`,
        age_22_population = `Age 22`,
        age_23_population = `Age 23`,
        age_24_population = `Age 24`,
        ey_population,
        primary_population,
        secondary_population,
        young_population,
        over_25_population,
        `age_16_17_population`,
        `age_16_18_population`,
        `age_19_21_population`,
        `age_22_24_population`
    ) |>
    group_by(area_level, area_code) |>
    summarise(
        across(ends_with("_population"), sum)
    )
    if (any(is.na(young_population))) warnings("Some records have NA values.")


    # 4. Calculate percentages of population for each area
    young_population <-
    young_population |>
    mutate(
        across(
        c(starts_with("age_"), "ey_population", "primary_population", "secondary_population", "young_population", "over_25_population", "age_16_17_population", "age_16_18_population", "age_19_21_population", "age_22_24_population"),
        \(x) {
            janitor::round_half_up(x / total_population * 100, 5)
        },
        .names = "{.col}_percent"
        )
    )
    return(young_population)
}


prep_area_send_download <- function(area_send_data) {
    #' Uploads the area send MI/OS 
    #' Adds sentences for the outcomes and next inspection dates
    #' Joins with la code look up table to get the la_code
    #'
    #' Args:
    #'   area_send_data: (data.frame) the data from OS/MI file.
    #'
    #' Returns:
    #'   A data.frame with the area codes, names, and inspection details
    #' 
    
    area_send_data <- area_send_data |>
    rename(local_area_partnership = "Local area partnership",
        ofsted_region = "Ofsted region",
        inspection_start_date = "Inspection start date",
        publication_date = "Inspection publication date",
        outcome =  "Inspection outcome",
        priority_action_plan_required = "Priority action plan required?",
        number_of_areas_for_priority_action = "Number of areas for priority action"
        ) |>
        mutate(
            outcome_sentence = case_when(
            outcome %in% c("Typically positive experiences and outcomes") ~ 
                "The local area partnership's SEND arrangements typically lead to 
                <b>positive experiences and outcomes for children and young people with SEND</b>. 
                The local area partnership is taking action where improvements are needed.",
            outcome %in% c("Inconsistent experiences and outcomes") ~ 
                "The local area partnership's arrangements lead to 
                <b>inconsistent experiences and outcomes for children and young people with SEND</b>. 
                The local area partnership must work jointly to make improvements.",
            outcome %in% c("Widespread and/or systemic failings") ~ 
                "There are <b>widespread and/or systemic failings leading to significant concerns 
                about the experiences and outcomes of children and young people with SEND</b>, 
                which the local area partnership must address urgently. 
                The local area partnership must prepare and submit a priority area SEND action plan 
                addressing the areas for priority action that we identified.",
            TRUE ~ outcome),
            next_inspection = case_when(
            outcome %in% c("Typically positive experiences and outcomes") ~ "The next full area SEND inspection will be within approximately 5 years.",
            outcome %in% c("Inconsistent experiences and outcomes") ~ "The next full area SEND inspection will be within approximately 3 years.",
            outcome %in% c("Widespread and/or systemic failings") ~ "A monitoring inspection will be carried out within approximately 18 months. The next full area SEND inspection will be within approximately 3 years.",
            TRUE ~ outcome),
            number_of_areas_for_priority_action = replace_na(number_of_areas_for_priority_action, 0), # This has to be 0 if NA because of how data in displayed in the app
            inspection_start_date = as.Date(inspection_start_date , format = "%d/%m/%Y"),
            publication_date = as.Date(publication_date , format = "%d/%m/%Y")
        ) |>
        select(
            local_area_partnership, 
            ofsted_region, 
            inspection_start_date, 
            publication_date, 
            outcome, 
            outcome_sentence, 
            priority_action_plan_required, 
            number_of_areas_for_priority_action, 
            next_inspection
        )
        
    # get la name lookup data from staging database
    lookup_data <- get_la_name_ons_codes()

    # joined with la name lookup table
    area_send_data_joined <- left_join(
        area_send_data,
        lookup_data,
        by = c("local_area_partnership" = "la_name")
    ) |>
    rename(la_code = ons_code)
}


prep_idaci_score_download <- function(iod_scores,lsoa_msoa_lookup,population,idaci_la_data) {
    #' Aggregates IDACI values across national, Local Authority and MSOA geography
    #' 
    #' This function calculates and extracts IDACI values from LSAO output of the IoD statistical release.
    #' We use a weighted average with respect to child population to calculate the IDACI rates on
    #' the MSOA resolution. IoD 2025 statistical report can be found here: 
    #' https://www.gov.uk/government/statistics/english-indices-of-deprivation-2025
    #' 
    #' @param iod_scores Dataframe from the IoD 2025 statistical release including IDACI data at LSOA resolution.
    #' @param lsoa_msoa_lookup Dataframe indicating which LSOA's are contained in each MSOA.
    #' @param population Dataframe of published child populations across each MSOA
    #' @param idaci_la_data Dataframe from IoD 2025 statistical release including IDACI data at local authority resolution
    #' 
    #' @return Dataframe of IDACI rates for each layer of geography, MSOA, LA and national.
    n_lsoa <- 33755
    n_msoa <- 6856

    iod_scores <- iod_scores |>
    select(
        LSOA21CD = `LSOA code (2021)`,
        idaci_score = `Income Deprivation Affecting Children Index (IDACI) Score (rate)`,
        child_population = `Dependent Children aged 0-15: mid 2022`
    )
    if (any(is.na(iod_scores))) stop("The Indices of Deprivation data has NAs: check the source data file.")


    lsoa_msoa_lookup <- lsoa_msoa_lookup |>
    select(
        LSOA21CD, MSOA21CD, LAD22CD
    ) |>
    distinct(LSOA21CD, .keep_all = TRUE) |>
    filter(str_detect(LSOA21CD, "^E"))
    if (any(is.na(lsoa_msoa_lookup))) stop("The LSOA-MSOA lookup has NAs: check the source data file.")

    population <- population |>
    mutate(
        child_population_NOMIS = `Aged 4 years and under` + `Aged 5 to 9 years` + `Aged 10 to 15 years`
    ) |>
    select(
        code = mnemonic,
        child_population_NOMIS
    )
    if (any(is.na(population$child_population_NOMIS))) stop("Some LSOA(s) and/or MSOA(s) do not have a population value: check the source data file.")

    # 1. Join the IDACI LSOA data to the LSOA-to-MSOA lookup.
    idaci_lsoa_msoa <-
        left_join(
            iod_scores,
            lsoa_msoa_lookup,
            by = "LSOA21CD"
        )
    if (nrow(idaci_lsoa_msoa) != n_lsoa) stop("Number of LSOAs in idaci_lsoa_msoa is incorrect: check the joins.")
    if (any(is.na(idaci_lsoa_msoa$idaci_score))) stop("Some LSOA(s) do not have a population value: check the joins.")

    # 2. Join the IDACI LSOA-MSOA data to the Census 2021 population data. This will be multistep as we need to join both the LSOA and the MSOA populations.
    idaci_lsoa_msoa_pop <-
        left_join(
            idaci_lsoa_msoa,
            population,
            by = c("MSOA21CD" = "code"),
            suffix = c("", "_msoa")
        ) 
    if (nrow(idaci_lsoa_msoa_pop) != n_lsoa) stop("Number of MSOAs in idaci_msoa is incorrect: check the joins.")
    if (any(is.na(idaci_lsoa_msoa_pop$child_population))) stop("Some LSOA(s) do not have a population value: check the joins.")
    if (any(is.na(idaci_lsoa_msoa_pop$child_population_NOMIS))) stop("Some MSOA(s) do not have a population value: check the joins.")

    
    # 3. Calculate the population-weighted IDACI score for 2021 MSOAs.
    idaci_msoa <-
        idaci_lsoa_msoa_pop |>
        mutate(weighted_score = idaci_score * child_population) |>
        group_by(MSOA21CD, LAD22CD) |>
        summarise(
            idaci_score = round_half_up(sum(weighted_score) / unique(child_population_NOMIS)*100, 2),
            .groups = "drop"
        ) |> 
        mutate(geography_level = "MSOA") |>
        ungroup() |>
        group_by(LAD22CD) |> 
        arrange(idaci_score) |>
        mutate(rank_within_LA_percentile = 1 - round_half_up(percent_rank(idaci_score),4),
               rank_within_LA_integer = row_number()) 
    # Automate or change the number of MSOAs.
    if (nrow(idaci_msoa) != n_msoa) stop("Number of MSOAs in idaci_msoa is incorrect: check the joins.")
    if (any(is.na(idaci_msoa$idaci_score))) stop("Some MSOA(s) do not have an IDACI score: check the joins.")


    # 4. Read LA Data
    idaci_la_data <-idaci_la_data |>
    mutate(
        code_urn = `Upper Tier Local Authority District code (2024)`,
        idaci_score = round_half_up(`IDACI - Average score` * 100, 2),
        geography_level = "LA"
    ) |>
    select(
        code_urn,
        idaci_score,
        `IDACI - Proportion of LSOAs in most deprived 10% nationally`,
        geography_level
    )

    average_la <- mean(idaci_la_data$idaci_score)

    national_data <- data.frame(
        code_urn=c("E92000001"), 
        idaci_score=average_la, 
        `IDACI - Proportion of LSOAs in most deprived 10% nationally`=-999,
        geography_level = "National",
        check.names=FALSE
        )


    # 5. Rename columns to match those in the table already.
    df_to_write <-
        idaci_msoa |>
        rename(
            code_urn = MSOA21CD,
        )

    # 6. Combine rows and add ranking for each geography level.
    idaci_score <-
        dplyr::bind_rows(
            idaci_la_data,
            national_data,
            df_to_write
        ) |>
        rename(
            idaci_low_proportion = `IDACI - Proportion of LSOAs in most deprived 10% nationally`
        ) |>
        group_by(geography_level) |>
        arrange(desc(idaci_score)) |>
        mutate(rank_national_percentile = 1 - round_half_up(percent_rank(idaci_score), 4),
               rank_national_integer = row_number(idaci_score)) |>
        select(-LAD22CD) |>
        arrange(desc(idaci_score), .by_group = TRUE)
    
    idaci_score <- replace(idaci_score, is.na(idaci_score), -999)
    return(idaci_score)
}


prep_health_index_download <- function(health_data_ons) {
    #' Extracts and filters the ONS health index data from the
    #' It manually adds rows for Cumberland, Westmorland and Furness, City of London, 
    #' and Isles of Scilly.
    #'
    #' Args:
    #'   health_data_ons: (data.frame) the data from ons file.
    #'
    #' Returns:
    #'   A data.frame with the area codes, names, area type, and health indices
    #'     
    health_index_data <- health_data_ons |>
    select(
        area_code = `Area Code`,
        area_name = `Area Name`,
        area_type = `Area Type [Note 3]`,
        health_index_2021 = `2021`
    ) |>
    mutate(
        area_name = ifelse(area_name == "ENGLAND", "England", area_name),
        health_index_2021 = as.numeric(health_index_2021),
        area_code = case_when(
            area_code %in% c("E10000023") ~ "E06000065",
            area_code %in% c("E10000027") ~ "E06000066",
            area_code %in% c("E12000003", "E12000001") ~ "E12000099",
            TRUE ~ area_code)
    )|>
    group_by(area_code, area_name, area_type) |>
    summarise(
        health_index_2021 = sum(health_index_2021),
    )

    # Check for missing values
    if (any(is.na(health_index_data))) {
        stop("The health index data has NAs: check the source data file.")
    }

    # 3. Add missing data for Cumberland, Westmorland and Furness, City of London, Isles of Scilly
    missing_areas <- tibble(
        area_code = c("E06000063", "E06000064", "E06000053", "E09000001")
    )

    missing_areas <- missing_areas |>
    mutate(
        area_name = case_when(
            area_code == "E06000063" ~ "Cumberland",
            area_code == "E06000064" ~ "Westmorland and Furness",
            area_code == "E06000053" ~ "Isles of Scilly",
            area_code == "E09000001" ~ "City of London"
        ),
        area_type = "UTLA",
        health_index_2021 = -999
    )

    # 4. Combine all rows into the staging table
    health_index <-
    bind_rows(
        health_index_data,
        missing_areas
    )

    if(nrow(health_index) != 345) stop("Incorrect number of rows, check data")
    if(any(is.na(health_index))) stop("NA's Present in data")

    return(health_index)
}


prep_eal_download <- function(eal_data_dfe) {
    #' Extracts and filters the DfE EAL data from the
    #' schools-pupils-and-their-characteristics zip file. It also combines
    #' NE and Y&H regions into one.
    #'
    #' Args:
    #'   eal_data_dfe: (data.frame) the data from  `spc_pupils_ethnicity_and_language_.csv`` file.
    #'
    #' Returns:
    #'   A data.frame with the area codes and EAL percentages.
    eal_download <- eal_data_dfe |>
        slice_max(time_period) |>
        filter(
            phase_type_grouping %in% c("Total", "State-funded AP school", "State-funded primary", 
                                        "State-funded secondary", "State-funded special school", 
                                        "Non-maintained special school", "State-funded nursery"),
            ethnicity_minor == "Total",
            language %in% c("Known or believed to be other than English", "Total")
        ) |>
        mutate(
            phase_type_grouping = case_when(
                str_detect(phase_type_grouping, "primary") ~ "primary",
                str_detect(phase_type_grouping, "secondary") ~ "secondary",
                str_detect(phase_type_grouping, "nursery") ~ "nursery",
                str_detect(phase_type_grouping, "AP") ~ "ap",
                str_detect(phase_type_grouping, "Total") ~ "total",
                str_detect(phase_type_grouping, "State-funded special") ~ "special",
                str_detect(phase_type_grouping, "Non-maintained special") ~ "nm_special",
            )
        )

    eal_la <-
        eal_download |>
        filter(
            geographic_level %in% c("Local authority"),
            language == "Known or believed to be other than English"
        ) |>
        pivot_wider(
            names_from = language,
            values_from = c(headcount, percent_of_pupils)
        ) |>
        select(
            code_urn = new_la_code,
            phase_type_grouping,
            eal_number = `headcount_Known or believed to be other than English`,
            eal_percent = `percent_of_pupils_Known or believed to be other than English`
        )
    if (length(unique(eal_la$code_urn)) != LA_COUNT) stop("Number of local authorities is 
                                                      incorrect: check the data and filters.")
    if (any(is.na(eal_la$eal_percent))) stop("Some LA(s) are missing FSM values: check the data.")

    eal_nat <-
        eal_download |>
        filter(
            geographic_level %in% c("National"),
            language == "Known or believed to be other than English"
        ) |>
        pivot_wider(
            names_from = language,
            values_from = c(headcount, percent_of_pupils)
        ) |>
        select(
            code_urn = country_code,
            phase_type_grouping,
            eal_number = `headcount_Known or believed to be other than English`,
            eal_percent = `percent_of_pupils_Known or believed to be other than English`
        )

    eal_reg <-
        eal_download |>
        filter(
            geographic_level == "Regional"
        ) |>
        select(code_urn = region_code, phase_type_grouping, language, headcount) |>
        pivot_wider(
            names_from = "language",
            values_from = "headcount"
        ) |>
        mutate(
        code_urn = combine_yorkshire_NE_regions(code_urn)
        ) |>
        group_by(code_urn, phase_type_grouping) |>
        summarise(
            eal_number = sum(`Known or believed to be other than English`),
            eal_percent = round_half_up(sum(`Known or believed to be other than English`) /
                                          sum(`Total`) * 100, 5)
        )
    if (length(unique(eal_reg$code_urn)) != REGION_COUNT) stop("Number of regions is incorrect: check the data and filters.")
    if (any(is.na(eal_reg$eal_number))) stop("Some region(s) are missing FSM values: check the data.")
    if (any(is.na(eal_reg$eal_percent))) stop("Some region(s) are missing FSM values: check the data.")

    bind_rows(
        eal_la,
        eal_reg,
        eal_nat
    ) |>
        pivot_wider(
            names_from = phase_type_grouping,
            values_from = c(eal_number, eal_percent),
            names_glue = "{phase_type_grouping}_{.value}",
        ) |>
        mutate(
            across(
                c(ends_with("number"), ends_with("percent")),
                \(.x) case_when(
                    is.na(.x) ~ -999,
                    TRUE ~ .x 
                )
            )
        ) |>
        rename(
            eal_number = total_eal_number,
            eal_percent = total_eal_percent
        )
}

prep_fsm_area_download <- function(fsm_data_dfe) {
    #' Filters the DfE fsm data from the
    #' schools-pupils-and-their-characteristics zip file. It also combines
    #' NE and Y&H regions into one.
    #'
    #' Args:
    #'   fsm_data_dfe: (data.frame) the data from  `spc_pupils_ethnicity_and_language_.csv`` file.
    #'
    #' Returns:
    #'   A data.frame with the area codes and fsm percentages.
    
    # 1. Load and filter data
    fsm_data <- fsm_data_dfe |>
        slice_max(time_period) |>
        filter(
            # At writing, this is all phases, but limiting now in case this changes
            phase_type_grouping %in% c("Total", "State-funded AP school", "State-funded primary", 
                                       "State-funded secondary", "State-funded special school", 
                                       "Non-maintained special school", "Independent school"),
            fsm %in% c(
                "known to be eligible for free school meals (used for FSM in Performance Tables)",
                "number of pupils (used for FSM in Performance Tables)"
            )
        ) |>
        select(geographic_level, country_code, country_name, region_code, region_name, new_la_code, 
        phase_type_grouping, fsm, headcount, percent_of_pupils)

    # 2. Grab LA-level data
    la_fsm <- fsm_data |>
        filter(
            geographic_level == "Local authority",
            str_detect(fsm, "known")
        ) |>
        select(
            code_urn = new_la_code,
            phase_type_grouping,
            fsm_number_pupils = headcount,
            fsm_percent = percent_of_pupils,
        ) 

    # Count the unique LA codes as not all have every type of provision
    if (length(unique(la_fsm$code_urn)) != LA_COUNT) stop("Number of local authorities is 
                                                      incorrect: check the data and filters.")
    if (any(is.na(la_fsm$fsm_number_pupils))) stop("Some LA(s) are missing FSM values: check the data.")
    if (any(is.na(la_fsm$fsm_percent))) stop("Some LA(s) are missing FSM values: check the data.")

    # 3. Get the regional-level data. Replace the codes for the North East and Yorkshire and The Humber regions to 'E12000099'. 
    # Then combine these values to get the percentage FSM for the Ofsted region.
    region_fsm <- fsm_data |>
        filter(
            geographic_level == "Regional"
        ) |>
        select(code_urn = region_code, phase_type_grouping, fsm, headcount) |>
        pivot_wider(
            names_from = "fsm",
            values_from = "headcount"
        ) |>
        mutate(
        code_urn = combine_yorkshire_NE_regions(code_urn)
        ) |>
        group_by(code_urn, phase_type_grouping) |>
        summarise(
            fsm_number_pupils = sum(`known to be eligible for free school meals (used for FSM in Performance Tables)`),
            fsm_percent = sum(`known to be eligible for free school meals (used for FSM in Performance Tables)`) / 
                              sum(`number of pupils (used for FSM in Performance Tables)`) * 100
        )
    if (length(unique(region_fsm$code_urn)) != REGION_COUNT) stop("Number of regions is incorrect: check the data and filters.")
    if (any(is.na(region_fsm$fsm_number_pupils))) stop("Some region(s) are missing FSM values: check the data.")
    if (any(is.na(region_fsm$fsm_percent))) stop("Some region(s) are missing FSM values: check the data.")

    # 4. Grab the national-level data.
    nation_fsm <- fsm_data |>
        filter(
            geographic_level == "National",
            str_detect(fsm, "known")
        ) |>
        select(
            code_urn = country_code,
            phase_type_grouping,
            fsm_number_pupils = headcount,
            fsm_percent = percent_of_pupils
        )

    # 5. Append the two tables.
    fsm_table <- bind_rows(
        la_fsm,
        region_fsm,
        nation_fsm
    ) |>
        mutate(
            fsm_percent = janitor::round_half_up(fsm_percent, 5)
    )

    fsm_table <- fsm_table %>%
        mutate(
            phase_type_grouping = case_when(
                phase_type_grouping == "Independent school" ~ "indy",
                phase_type_grouping == "State-funded nursery" ~ "nursery",  
                phase_type_grouping == "State-funded primary" ~ "primary",
                phase_type_grouping == "State-funded secondary" ~ "secondary",
                phase_type_grouping == "State-funded special school" ~ "special",
                phase_type_grouping == "State-funded AP school" ~ "ap",
                phase_type_grouping == "Non-maintained special school" ~ "nm_special",
                TRUE ~ phase_type_grouping  # keep all other values unchanged
            )
        )

        # pivot the table wider
    fsm_table <- pivot_wider(fsm_table, names_from = "phase_type_grouping", 
                    values_from = c("fsm_number_pupils", "fsm_percent"),
                    names_glue = "{phase_type_grouping}_{.value}")

    # rename the columns
    fsm_table <- rename(fsm_table,
        fsm_number_pupils = "Total_fsm_number_pupils", 
        fsm_percent = "Total_fsm_percent",
    )

    fsm_table <- replace(fsm_table, is.na(fsm_table), -999)

    return(fsm_table)
}


prep_schools_context <- function(schools_context_data, ey_context_data, postcode_db_table, fsm_table) {
    #' Recreates the stored procedure creating the schools context table
    #'
    #' Args:
    #'   schools_context_data: (data.frame) the data from  `schools_context_data` from schools daily SON
    #'   ey_context_data: (data.frame) the data from  `ey_context_data` from EY external MI
    #'   postcode_db_table: table of postcodes and msoa information
    #'   fsm_table: table with fsm information at provider level
    #'
    #' Returns:
    #'   A data.frame with the area codes and school/EY context information

    schools_context_data <- schools_context_data |> 
    select(
        urn = URN,
        ofsted_phase = `Ofsted phase`,
        phase_of_education = `Phase of education`,
        type_of_education = `Type of education`,
        sixth_form = `Sixth form`,
        provider_faith_grouping = `Provider Faith Grouping`,
        ofsted_region = `Ofsted region`,
        local_authority = `Local authority`,
        parliamentary_constituency = `Parliamentary constituency`,
        `address_line_1`,
        `address_line_2`,
        `address_line_3`,
        `town`,
        `county`,
        postcode = `Postcode`,
        number_on_roll = `Total number of pupils`,
        `Statutory lowest age`,
        `Statutory highest age`,
        # Place these below at end to fix driver bug
        # `nvarchar(max)` fields at the end
        provider_faith_ethos = `Provider Faith - Ethos`,
        single_academy_trust_uid = `Standalone trust UID`,
        multi_academy_trust_uid = `Multi-academy trust UID`,
        single_academy_trust_name = `Standalone trust Name`,
        multi_academy_trust_name = `Multi-academy trust name`,
        school_name = `School name`
    ) |>
    collect() |>
    mutate(
        school_name = trimws(school_name),
        ofsted_phase = case_when(
                phase_of_education == "All Through" ~ "All-through",
                TRUE ~ ofsted_phase
            ),
        postcode = str_to_upper(str_remove(postcode, "[:space:]*$")),
        sixth_form = str_replace_all(sixth_form, "Not applicable", "Does not have a sixth form"),
        combined_academy_trust_uid = case_when(
            !is.na(multi_academy_trust_uid) ~ multi_academy_trust_uid,
            !is.na(single_academy_trust_uid) ~ single_academy_trust_uid,
            TRUE ~ "0"
        ),
        combined_academy_trust_name = case_when(
            !is.na(multi_academy_trust_name) ~ multi_academy_trust_name,
            !is.na(single_academy_trust_name) ~ single_academy_trust_name,
            TRUE ~ "0"
        ),
        across(
            c(
                address_line_2, address_line_3, town, county,
                single_academy_trust_uid, single_academy_trust_name,
                multi_academy_trust_uid, multi_academy_trust_name
            ),
            \(x) {
                case_when(
                    is.na(x) ~ "0",
                    TRUE ~ x
                )
            }
        ), 
        age_range = case_when(
            !is.na(`Statutory lowest age`) & !is.na(`Statutory highest age`) ~ paste0(`Statutory lowest age`, "–", `Statutory highest age`),
            TRUE ~ NA
        )
    ) |> 
    select(-c(phase_of_education, `Statutory lowest age`, `Statutory highest age`))

    # get and process the ey provider information
    ey_context_data <- ey_context_data |>
    filter(
        status == "active",
        provider_type %in% c("Childcare on non-domestic premises", "Childminder without domestic premises")
    ) |>
    select(
        urn = URN,
        ofsted_phase = provider_type,
        ofsted_region = address_ofsted_region,
        local_authority = address_local_authority,
        parliamentary_constituency = address_parliamentary_constituency,
        address_line_1 = address_line_1,
        address_line_2 = address_line_2,
        address_line_3 = address_line_3,
        town,
        postcode = Postcode,
        school_name = name,
        number_on_roll = `Places with Estimates`,
        lower_age_eyr,
        upper_age_eyr,
        special_consideration
    ) |>
    collect() |>
    mutate(
        school_name = case_when(
            !is.na(special_consideration) ~ 'REDACTED',
            TRUE ~ school_name
        ),
        postcode = case_when(
            !is.na(special_consideration) ~ 'REDACTED',
            TRUE ~ postcode
        ),
        address_line_1 = case_when(
            !is.na(special_consideration) ~ 'REDACTED',
            TRUE ~ address_line_1
        ),
        address_line_2 = case_when(
            !is.na(special_consideration) ~ 'REDACTED',
            TRUE ~ address_line_2
        ),
        address_line_3 = case_when(
            !is.na(special_consideration) ~ 'REDACTED',
            TRUE ~ address_line_3
        ),
        town = case_when(
            !is.na(special_consideration) ~ 'REDACTED',
            TRUE ~ town
        ),
        postcode = str_to_upper(str_remove(postcode, "[:space:]*$")),
        ofsted_phase = case_when(
            str_detect(ofsted_phase, "Childminder") ~ "Childminder",
            str_detect(ofsted_phase, "Childcare") ~ "Childcare",
            TRUE ~ ofsted_phase
        ),
        age_range = case_when(
            !is.na(lower_age_eyr) & !is.na(upper_age_eyr) ~ paste0(lower_age_eyr, "–", upper_age_eyr),
            TRUE ~ 'EY'
        ),
        school_name = trimws(school_name),
        number_on_roll = round_half_up(number_on_roll, 0)
    ) |> 
    select(-c(lower_age_eyr, upper_age_eyr, special_consideration))

    # get the postcode information
    postcode_db_table <- postcode_db_table |>
    select(
        postcode,
        msoa_region_code = super_output_area_mid_2021,
        latitude,
        longitude = longditude
    ) |>
    collect() |>
    mutate(
        postcode = str_to_upper(str_remove(postcode, "[:space:]*$"))
    )

    fsm_table <- fsm_table |>
    select(code_urn, fsm_percent) |>
    collect()

    schools_joined <- schools_context_data |>
        left_join(postcode_db_table, by = "postcode") |>
        left_join(fsm_table, by = c("urn" = "code_urn")) |>
        mutate(
            remit = "Schools"
        ) 

    ey_joined <-
        ey_context_data |>
        left_join(postcode_db_table, by = "postcode") |>
        mutate(
            urn = str_c("EY_", urn),
            remit = "EY"
        ) 

    source_tables_joined <-
    bind_rows(
            schools_joined,
            ey_joined
        ) |>
    mutate(
        across(
            c(
                type_of_education, sixth_form,
                provider_faith_grouping, provider_faith_ethos,
                #address_line_2, address_line_3,
                town, county,
                combined_academy_trust_uid, combined_academy_trust_name,
                single_academy_trust_uid, single_academy_trust_name,
                multi_academy_trust_uid, multi_academy_trust_name
            ),
            \(x) {
                case_when(
                    is.na(x) ~ "0",
                    TRUE ~ x
                )
            }
        )
    )

    la_code_table <- get_la_name_ons_codes()

    final_table <- source_tables_joined |>
        left_join(la_code_table, by = c("local_authority" = "la_name")) |>
        rename(la_code = ons_code) |>
        filter(!is.na(latitude))

    return(final_table)
}


prep_provider_inspections_outcomes <- function(providers, schools_inspections_data, ey_inspections_data) {
    #' Recreates the stored procedure creating the provider inspection outcomes table
    #'
    #' Args:
    #'   providers: (data.frame) the data from the `_schools_context` table
    #'   schools_inspections_data: (data.frame) the data from schools daily SON
    #'   ey_inspections_data: (data.frame) the data from the ey daily SON
    #'
    #' Returns:
    #'   A data.frame with the area codes and provider inspection outcome information

    schools_inspections_data <- schools_inspections_data |> 
    filter(
        !is.na(`Publication date`)
    ) |>
    select(urn = URN,
        multi_academy_trust_uid = `Multi-academy trust UID`,
        event_type_grouping = `Event type grouping`,
        urn_at_inspection = `URN at Inspection`,
        inspection_type = `Inspection type`,
        inspection_start_date = `Inspection start date`,
        inspection_end_date = `Inspection end date`,
        overall_effectiveness = `Overall effectiveness`,
        sixth_form_provision = `Sixth form provision (where applicable)`,
        early_years_provision = `Early years provision (where applicable)`,
        outcomes_for_children_and_learners = `Outcomes for children and learners`,
        quality_of_teaching_learning_and_assessment = `Quality of teaching, learning and assessment`,
        quality_of_education = `Quality of education`,    
        personal_development_behaviour_and_welfare = `Personal development, behaviour and welfare`,
        personal_development = `Personal development`,
        behaviour_and_attitude = `Behaviour and attitudes`,
        effectiveness_of_leadership_and_management = `Effectiveness of leadership and management`,
        safeguarding_is_effective = `Safeguarding is effective?`,
        number_of_ungraded_inspections_since_last_graded_inspection = `Number of ungraded inspections since last graded inspection`,
        date_of_latest_ungraded_inspection = `Date of latest ungraded inspection`,
        ungraded_inspection_overall_outcome = `Ungraded inspection overall outcome`,
        ungraded_inspection_urn_at_inspection = `Ungraded inspection URN at Inspection`,
    ) |>
    collect() |>
    mutate(
        framework = case_when(
                inspection_start_date >= '2024-09-01' ~ 'EIF_2024',
                inspection_start_date >= '2019-09-01' & inspection_start_date < '2024-09-01' ~ 'EIF',
                inspection_start_date >= '2015-09-01' & inspection_start_date < '2019-09-01' ~ 'CIF',
                inspection_start_date >= '2012-09-01' & inspection_start_date < '2015-09-01' ~ 'Pre-CIF_1215',
                inspection_start_date < '2012-09-01' ~ 'Pre-CIF_pre12',
                TRUE ~ 'Unknown')
    ) |>
    mutate(
        multi_academy_trust_uid = if_else(is.na(multi_academy_trust_uid), "0", multi_academy_trust_uid),
        overall_effectiveness = case_when(
            is.na(overall_effectiveness) ~ "9",
            overall_effectiveness == "Not judged" ~ "9",
            TRUE ~ overall_effectiveness
        ),
        sixth_form_provision = if_else(is.na(sixth_form_provision), "9", sixth_form_provision),
        early_years_provision = if_else(is.na(early_years_provision), "9", early_years_provision),
        outcomes_for_children_and_learners = if_else(is.na(outcomes_for_children_and_learners), "9", outcomes_for_children_and_learners),
        quality_of_teaching_learning_and_assessment = if_else(is.na(quality_of_teaching_learning_and_assessment), "9", quality_of_teaching_learning_and_assessment),
        quality_of_education = if_else(is.na(quality_of_education), "9", quality_of_education),
        personal_development_behaviour_and_welfare = if_else(is.na(personal_development_behaviour_and_welfare), "9", personal_development_behaviour_and_welfare),
        personal_development = if_else(is.na(personal_development), "9", personal_development),
        behaviour_and_attitude = if_else(is.na(behaviour_and_attitude), "9", behaviour_and_attitude),
        effectiveness_of_leadership_and_management = if_else(is.na(effectiveness_of_leadership_and_management), "9", effectiveness_of_leadership_and_management),
        safeguarding_is_effective = if_else(is.na(safeguarding_is_effective), "9", safeguarding_is_effective),
        number_of_ungraded_inspections_since_last_graded_inspection = if_else(is.na(number_of_ungraded_inspections_since_last_graded_inspection), 9, number_of_ungraded_inspections_since_last_graded_inspection),
        ungraded_inspection_overall_outcome = if_else(is.na(ungraded_inspection_overall_outcome), "9", ungraded_inspection_overall_outcome),
        ungraded_inspection_urn_at_inspection = if_else(is.na(ungraded_inspection_urn_at_inspection), "9", ungraded_inspection_urn_at_inspection)
    )

    # Early years inspections data
    # Filter to only the relevant inspection types
    ey_inspections_data <- ey_inspections_data |>
    filter(MR_Event_type_grouping %in% c(
        "Early years register (full Inspection)",
        "Early years register (No children on roll)",
        "Early years register (Out-of-school day care)",
        "Childcare register"
    )) |>
        collect()

    # Pull out the EY providers
    providers <- providers |>
        filter(remit == "EY") |>
        collect()


    # Recreating the ExtMi table
    ey_mi <- providers |>
        # join for full inspection
        left_join(
            ey_inspections_data |>
            filter(MR_Event_type_grouping == "Early years register (full Inspection)") |>
            mutate(join_urn = paste0("EY_", URN)),
            by = c("urn" = "join_urn")
        ) |>
        # join for NCOR
        left_join(
            ey_inspections_data |>
            filter(MR_Event_type_grouping == "Early years register (No children on roll)",
                    eyr_register_flag == "Y") |>
            mutate(join_urn = paste0("EY_", URN)),
            by = c("urn" = "join_urn"),
            suffix = c("", ".NCOR")
        ) |>
        # join for OOSDC
        left_join(
            ey_inspections_data |>
            filter(MR_Event_type_grouping == "Early years register (Out-of-school day care)") |>
            mutate(join_urn = paste0("EY_", URN)),
            by = c("urn" = "join_urn"),
            suffix = c("", ".OOSDC")
        ) |>
        # join for CR
        left_join(
            ey_inspections_data |>
            filter(MR_Event_type_grouping == "Childcare register",
                    eyr_register_flag == "N") |>
            mutate(join_urn = paste0("EY_", URN)),
            by = c("urn" = "join_urn"),
            suffix = c("", ".CR")
        ) |>
    select(
        urn,
        school_name,
        provider_type = ofsted_phase,
        status,
        special_consideration,
        publication_consent_withheld,
        eyr_register_flag,
        ccr_register_flag,
        vcr_register_flag,
    
        `Event number` = `MRFULL_Event number`,
        `Event type`   = `MRFULL_Event type`,
        `Event_type_grouping` = `MRFULL_Event_type_grouping`,
        `Event End Date` = `MRFULL_Event End Date`,
        `Event status` = `MRFULL_Event status`,
        `First publication date` = `MRFULL_First publication date`,
        `Last publication date` = `MRFULL_Last publication date`,
        `Overall effectiveness` = `MRFULL_Overall effectiveness`,
        `Overall effectiveness text` = `MRFULL_Overall effectiveness text`,
        `Quality of education` = `MRFULL_Quality of Education`,
        `Effectiveness of leadership and management` = `MRFULL_Effectiveness of leadership and management`,
        `Quality of teaching, learning and assessment` = `MRFULL_Quality of teaching, learning and assessment`,
        `Personal development, behaviour and welfare` = `MRFULL_Personal development, behaviour and welfare`,
        `Personal development` = `MRFULL_Personal development`,
        `Behaviour and attitudes` = `MRFULL_Behaviour and attitudes`,
        `Outcomes for children` = `MRFULL_Outcomes for children`,
        `Safeguarding is effective?` = `MRFULL_Safeguarding is effective?`,
        `CCR requirements suitability` = `MRFULL_CCR requirements suitability`,
        `VCR requirements suitability` = `MRFULL_VCR requirements suitability`,
        
        # NCOR fields
        `NCOR - Event number` = `MR_Event number.NCOR`,
        `NCOR - Event type` = `MR_Event type.NCOR`,
        `NCOR - Event_type_grouping` = `MR_Event_type_grouping.NCOR`,
        `NCOR - Event End Date` = `MR_Event End Date.NCOR`,
        `NCOR - Event status` = `MR_Event status.NCOR`,
        `NCOR - First publication date` = `MR_First publication date.NCOR`,
        `NCOR - Last publication date` = `MR_Last publication date.NCOR`,
        `NCOR - Overall effectiveness` = `MR_Overall effectiveness.NCOR`,
        
        # OOSDC fields
        `OOSDC - Event number` = `MR_Event number.OOSDC`,
        `OOSDC - Event type` = `MR_Event type.OOSDC`,
        `OOSDC - Event_type_grouping` = `MR_Event_type_grouping.OOSDC`,
        `OOSDC - Event End Date` = `MR_Event End Date.OOSDC`,
        `OOSDC - Event status` = `MR_Event status.OOSDC`,
        `OOSDC - First publication date` = `MR_First publication date.OOSDC`,
        `OOSDC - Last publication date` = `MR_Last publication date.OOSDC`,
        `OOSDC - Overall effectiveness` = `MR_Overall effectiveness.OOSDC`,
        
        # CR fields
        `CR - Event number` = `MR_Event number.CR`,
        `CR - Event type` = `MR_Event type.CR`,
        `CR - Event_type_grouping` = `MR_Event_type_grouping.CR`,
        `CR - Event End Date` = `MR_Event End Date.CR`,
        `CR - Event status` = `MR_Event status.CR`,
        `CR - First publication date` = `MR_First publication date.CR`,
        `CR - Last publication date` = `MR_Last publication date.CR`,
        `CR - Overall effectiveness` = `MR_Overall effectiveness.CR`
    )

    # Determine the latest ungraded inspection and its type and outcome
    # Then select and rename columns to match the schools inspections data
    final_ey_df <- ey_mi |>
    mutate(
        # find latest date across the 3 inspection types (not including full)
        date_of_latest_ungraded_inspection = pmax(`NCOR - Event End Date`,
                        `OOSDC - Event End Date`,
                        `CR - Event End Date`,
                        na.rm = TRUE),
        # inspection type depends on which date matched
        inspection_type = case_when(
        date_of_latest_ungraded_inspection == `NCOR - Event End Date` ~ "No childen on roll",
        date_of_latest_ungraded_inspection == `OOSDC - Event End Date` ~ "Out of School Club",
        date_of_latest_ungraded_inspection == `CR - Event End Date` ~ "Childcare register",
        TRUE ~ NA_character_
        ),
        # outcome depends on same match
        ungraded_inspection_overall_outcome = case_when(
        date_of_latest_ungraded_inspection == `NCOR - Event End Date` ~ `NCOR - Overall effectiveness`,
        date_of_latest_ungraded_inspection == `OOSDC - Event End Date` ~ `OOSDC - Overall effectiveness`,
        date_of_latest_ungraded_inspection == `CR - Event End Date` ~ `CR - Overall effectiveness`,
        TRUE ~ NA_character_
        )
    ) |>
    transmute(
        urn,
        multi_academy_trust_uid = NA,
        event_type_grouping     = Event_type_grouping,
        urn_at_inspection       = urn,
        inspection_type,
        inspection_start_date   = `Event End Date`,
        inspection_end_date     = `Event End Date`,
        overall_effectiveness   = `Overall effectiveness`,
        sixth_form_provision    = NA,
        early_years_provision   = NA,
        outcomes_for_children_and_learners = NA,
        quality_of_teaching_learning_and_assessment = NA,
        quality_of_education    = `Quality of education`,
        personal_development_behaviour_and_welfare = NA,
        personal_development    = `Personal development`,
        behaviour_and_attitude  = `Behaviour and attitudes`,
        effectiveness_of_leadership_and_management = `Effectiveness of leadership and management`,
        safeguarding_is_effective = `Safeguarding is effective?`,
        number_of_ungraded_inspections_since_last_graded_inspection = NA,
        date_of_latest_ungraded_inspection,
        ungraded_inspection_overall_outcome,
        ungraded_inspection_urn_at_inspection = urn,
        framework = "EY"
    )

    # combine the ey and schools inspection tables
    source_tables_joined <-
    bind_rows(
            schools_inspections_data,
            final_ey_df
        ) |>
    mutate(
        multi_academy_trust_uid = case_when(
                    is.na(multi_academy_trust_uid) ~ "0",
                    TRUE ~ multi_academy_trust_uid
                ),
        across(
            c(
                overall_effectiveness,
                sixth_form_provision, early_years_provision,
                outcomes_for_children_and_learners, quality_of_teaching_learning_and_assessment,
                quality_of_education, personal_development_behaviour_and_welfare,
                personal_development, behaviour_and_attitude,
                effectiveness_of_leadership_and_management, safeguarding_is_effective,
                number_of_ungraded_inspections_since_last_graded_inspection, 
                ungraded_inspection_overall_outcome, 
                ungraded_inspection_urn_at_inspection
            ),
            \(x) {
                case_when(
                    is.na(x) ~ "9",
                    TRUE ~ as.character(x)
                )
            }
        )
    )
    
    return(source_tables_joined)
}

prep_fsm_school_download <- function(fsm_data_school_dfe) {
    #' Filters the DfE fsm school-level data from the
    #' schools-pupils-and-their-characteristics zip file.
    #'
    #' Args:
    #'   fsm_data_school_dfe: (data.frame) the data from  `spc_school_level_underlying_data.csv` file.
    #'
    #' Returns:
    #'   A data.frame with the school codes and fsm percentages.
    fsm_data_school_dfe |>
        dplyr::filter(
            time_period == 202425,
        ) |>
        transmute(
            code_urn = as.character(urn),
            # Some schools have values suppressed or not present. These are included as NA.
            fsm_number_pupils = as.numeric(case_when(
                `number of pupils known to be eligible for free school meals (Performance Tables)` == "z" ~ NA,
                TRUE ~ `number of pupils known to be eligible for free school meals (Performance Tables)`
            )),
            fsm_percent = as.numeric(case_when(
                `% of pupils known to be eligible for free school meals (Performance Tables)` == "z" ~ NA,
                TRUE ~ `% of pupils known to be eligible for free school meals (Performance Tables)`
		    ))
        )
}


prep_ey_pp_area_download <- function(ey_pp_data_dfe) {
    #' Filters the DfE early years pupil premium data. It also combines
    #' NE and Y&H regions into one.
    #'
    #' Args:
    #'   ey_pp_data_dfe: (data.frame) the data from
    #'  `3_early_years_provision_disadvantaged_children_2018_2025.csv` 
    #'   from `funded-early-education-and-childcare_2025.zip` or equivalent file.
    #'
    #' Returns:
    #'   A data.frame with the area codes, numbers, and percentage
    #' 
    eypp_data <- ey_pp_data_dfe |>
    filter(
        time_period == max(time_period),
        age == "Total",
        year_group == "Total",
        basis_for_funding == "Total",
        disadvantage_type == 'Early years pupil premium',
        !(geographic_level == "Regional" & region_name %in% c("Inner London", "Outer London")) # filter out the inner and outer london regions
    ) |>
    mutate(
        code_urn = case_when(
            geographic_level == "Local authority" ~ new_la_code,
            geographic_level == "Regional" ~ region_code,
            geographic_level == "National" ~ country_code,
        ),
        code_urn = combine_yorkshire_NE_regions(code_urn),
        across(number_children, as.numeric)
    ) |>
    group_by(code_urn) |>
    summarise(
        number_children = sum(number_children),
    ) |>
    select(
        code_urn,
        number_children
    ) |>
    mutate(code_urn = case_when(
        code_urn == "E10000023" ~ "E06000065",
        code_urn == "E10000027" ~ "E06000066",
        TRUE ~ code_urn
    ))

    ey_pop <- get_population_data()

    eypp_data_join <-
    left_join(
        eypp_data,
        ey_pop,
        by = c("code_urn" = "area_code")
    ) |>
    mutate(
        percentage_pp = round_half_up((number_children / ey_population) * 100, 5),
    ) |>
    select(
        code_urn,
        number_children,
        percentage_pp
    )
    
    return(eypp_data_join)
}


prep_ey_funded_takeup_download <- function(ey_funded_takeup_data_dfe) {
    #' Filters the DfE early years funded and take up of places data. It also combines
    #' NE and Y&H regions into one.
    #'
    #' Args:
    #'   ey_pp_data_dfe: (data.frame) the data from 
    #'   `1_early_years_provision_children_registered_2018_2025.csv` 
    #'   from `funded-early-education-and-childcare_2025.zip` or equivalent file.
    #'
    #' Returns:
    #'   A data.frame with the area codes, numbers, and percentage
    #' 

    ey_funded_takeup_data <- ey_funded_takeup_data_dfe |>
        filter(
            time_period == max(time_period),
            age %in% c("2-year-olds","3-year-olds", "4-year-olds"),
            !(geographic_level == "Regional" & region_name %in% c("Inner London", "Outer London")) # filter out the inner and outer london regions
        ) |>
        mutate(
            across(
                c("number_children", "number_eligible_children", "percentage_eligible_children"),
                \(x) {
                    as.integer(case_when(
                    x %in% c("x", "z") ~ NA,
                    TRUE ~ x
                    ))
                }
            ),
            code_urn = case_when(
                geographic_level == "Local authority" ~ new_la_code,
                geographic_level == "Regional" ~ region_code,
                geographic_level == "National" ~ country_code,
            ),
            code_urn = combine_yorkshire_NE_regions(code_urn),
            code_urn = case_when(
                code_urn %in% c("E10000023") ~ "E06000065",
                code_urn %in% c("E10000027") ~ "E06000066",
                TRUE ~ code_urn
            )
        ) |>
        group_by(code_urn, age) |>
        summarise(
            across(c(number_children, number_eligible_children),sum),
            .groups = 'drop'
        ) |>
        mutate(
            takeup_percent = case_when(
                number_children == 0 & number_eligible_children == 0 ~ 0,
                TRUE ~ round_half_up((number_children / number_eligible_children) * 100, 2)
            )
        ) |> 
        select(
            code_urn,
            age,
            takeup_number = number_children,
            funded_number = number_eligible_children,
            takeup_percent
        )

    # get populations data from staging database
    ey_populations_data <- get_population_data() |>
        select(
            area_code,
            age_1_population,
            age_2_population,
            age_3_population,
            age_4_population
        )

    # join ey places data with population data
    ey_funded_takeup_data_joined <-
        ey_funded_takeup_data |>
        left_join(
            ey_populations_data,
            by = c("code_urn" = "area_code")
        ) 


    # calculate the column of the funded percentage 
    # number funded / population * 100
    final_df <-
        ey_funded_takeup_data_joined |>
        mutate(
            funded_percent = case_when(
                age == "2-year-olds" ~ round_half_up((funded_number / age_2_population) * 100,2),
                age == "3-year-olds" ~ round_half_up((funded_number / age_3_population) * 100,2),
                age == "4-year-olds" ~ round_half_up((funded_number / age_4_population) * 100,2),
                TRUE ~ NA
            )
        ) |> 
        select(
            code_urn,
            age,
            takeup_number,
            funded_number,
            takeup_percent,
            funded_percent
        ) 
    return(final_df)
}


prep_pp_area_download <- function(pp_data_dfe) {
    #' Filters the DfE pupil premium data from allocations and the conditions of grant for pupil premium publication. It also combines
    #' NE and Y&H regions into one.
    #'
    #' Args:
    #'   pp_data_dfe: (data.frame) the data from  `Pupil_Premium_2025_to_2026_indicative_allocations__June_2025_.ods` or equivalent file.
    #'
    #' Returns:
    #'   A data.frame with the area codes, phases and pupil premium percent.
    pp_data <-
        pp_data_dfe |>
        rename(
            "Primary pupils deprivation allocation (£)" = "Pupil Premium Allocation (£)...7",
            "Secondary pupils deprivation allocation (£)" = "Pupil Premium Allocation (£)...11",
            "Service child allocation (£)" = "Pupil Premium Allocation (£)...13",
            "Post-LAC allocation (£)" = "Pupil Premium Allocation (£)...15",
            "PP plus for Looked after children allocation (£)" = "Pupil Premium Allocation (£)...17"
        ) |>
        select(
            code_urn = `Local Authority Code`,
            la_name = `Local Authority Name`,
            n_pupils = `Number of pupils on roll`,
            n_primary_pupils = `Number of Primary pupils on roll`,
            n_secondary_pupils = `Number of Secondary pupils on roll`,
            pp_eligible_total = `Total pupils eligible for the Pupil Premium`,
            deprivation_pp_eligible_primary = `Number of Primary pupils eligible for the Deprivation Pupil Premium`,
            deprivation_pp_eligible_secondary = `Number of Secondary pupils eligible for the Deprivation Pupil Premium`

        ) |>
        mutate(
            across(n_pupils:pp_eligible_total, as.numeric),
            pp_percent_total = janitor::round_half_up(pp_eligible_total / n_pupils * 100, 5),
            dep_pp_percent_primary = janitor::round_half_up(deprivation_pp_eligible_primary / n_primary_pupils * 100, 5),
            dep_pp_percent_secondary = janitor::round_half_up(deprivation_pp_eligible_secondary / n_secondary_pupils * 100, 5),
            code_urn = case_when(
                la_name == "ENGLAND" ~ "E92000001",
                TRUE ~ as.character(code_urn)
            )
        ) |>
        filter(
            !is.na(code_urn),
            code_urn != "N/A"
        )

    ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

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
            pp_eligible_total = case_when(
                is.na(pp_eligible_total) ~ -999,
                TRUE ~ pp_eligible_total
            ),
            pp_percent_total = case_when(
                is.na(pp_percent_total) ~ -999,
                TRUE ~ pp_percent_total
            ),
            deprivation_pp_eligible_primary = case_when(
                is.na(deprivation_pp_eligible_primary) ~ -999,
                TRUE ~ deprivation_pp_eligible_primary
            ),
            dep_pp_percent_primary = case_when(
                is.na(dep_pp_percent_primary) ~ -999,
                TRUE ~ dep_pp_percent_primary
            ),
            deprivation_pp_eligible_secondary = case_when(
                is.na(deprivation_pp_eligible_secondary) ~ -999,
                TRUE ~ deprivation_pp_eligible_secondary
            ),
            dep_pp_percent_secondary = case_when(
                is.na(dep_pp_percent_secondary) ~ -999,
                TRUE ~ dep_pp_percent_secondary
            ),
        ) |>
        select(
            code_urn = ons_code,
            la_name = la_name.x,
            n_pupils, pp_eligible_total, pp_percent_total, deprivation_pp_eligible_primary, dep_pp_percent_primary, deprivation_pp_eligible_secondary, dep_pp_percent_secondary
        )
}

prep_sen_area_download <- function(sen_data) {
    #' Filters the DfE SEN data from the
    #' special-educational-needs-in-england data. It also combines
    #' NE and Y&H regions into one.
    #'
    #' Args:
    #'   sen_data: (data.frame) the data from  `sen_phase_type_new.csv` file.
    #'
    #' Returns:
    #'   A data.frame with the area codes, phase groupings, and SEN percentages.
    sen_data_area_dfe <- sen_data |>
    slice_max(time_period) |>
    filter(
        type_of_establishment == "Total",
        hospital_school == "Total"
    ) |>
    mutate(
        code_urn = combine_yorkshire_NE_regions(case_when(
        geographic_level == "Local authority" ~ new_la_code,
        geographic_level == "Regional" ~ region_code,
        geographic_level == "National" ~ country_code,
        )),
        across(
        c("total_pupils", "sen_support", "ehc_plan", "sen_support_percent", "ehc_plan_percent"),
            \(x) {
                NA_conversion(x)
            }
        )
    ) |>
    group_by(code_urn, phase_type_grouping) |>
    summarise(
        sen_support_number = sum(sen_support),
        sen_support_percent = round_half_up(sum(sen_support) / sum(total_pupils) * 100, 5),
        ehc_plan_number = sum(ehc_plan),
        ehc_plan_percent = round_half_up(sum(ehc_plan) / sum(total_pupils) * 100, 5),
        sen_all_number = sum(sen_support, ehc_plan),
        sen_all_percent = round_half_up(sum(sen_support, ehc_plan) / sum(total_pupils) * 100, 5),
        .groups = 'drop_last'
    ) |>
    select(
        code_urn,
        phase_type_grouping,
        sen_support_number,
        sen_support_percent,
        ehc_plan_number,
        ehc_plan_percent,
        sen_all_number,
        sen_all_percent
    ) |>
    filter(!code_urn %in% c("E12000003", "E12000001")) |>
    mutate(
        phase_type_grouping = case_when(
            phase_type_grouping == "Independent school" ~ "indy",
            phase_type_grouping == "State-funded nursery" ~ "nursery",  
            phase_type_grouping == "State-funded primary" ~ "primary",
            phase_type_grouping == "State-funded secondary" ~ "secondary",
            phase_type_grouping == "State-funded special school" ~ "special",
            phase_type_grouping == "State-funded AP school" ~ "ap",
            phase_type_grouping == "Non-maintained special school" ~ "nm_special",
            TRUE ~ phase_type_grouping  # keep all other values unchanged
            )
        )

    # pivot the table wider
    sen_data_area_dfe <- pivot_wider(sen_data_area_dfe, names_from = "phase_type_grouping", 
        values_from = c(ends_with("_number"), ends_with("_percent")),
        names_glue = "{phase_type_grouping}_{.value}")

    # rename the columns
    sen_data_area_dfe <- rename(sen_data_area_dfe,
        sen_support_number = "Total_sen_support_number", 
        ehc_plan_number = "Total_ehc_plan_number",
        sen_all_number = "Total_sen_all_number",
        sen_support_percent = "Total_sen_support_percent", 
        ehc_plan_percent = "Total_ehc_plan_percent",
        sen_all_percent = "Total_sen_all_percent",
    )

    sen_data_area_dfe <- replace(sen_data_area_dfe, is.na(sen_data_area_dfe), -999)

    if (nrow(sen_data_area_dfe) != N_COUNT) stop("Number of rows is incorrect.")

    return(sen_data_area_dfe)
}


prep_sen_ey_age_area_download <- function(sen_ey_age_data_area_dfe) {
    #' Filters the DfE SEN data from the
    #' special-educational-needs-in-england data. It also combines
    #' NE and Y&H regions into one.
    #'
    #' Args:
    #'   sen_ey_age_data_area_dfe: (data.frame) the data from  `sen_age_sex_tidy.csv` file.
    #'
    #' Returns:
    #'   A data.frame with the area codes and SEN percentages.
    sen_ey_age_data_area_dfe <- sen_ey_age_data_area_dfe |>
    slice_max(time_period) |>
    filter(
        phase_type_grouping == "Total",
        sen_status %in% c("Education, Health and Care plans","SEN support / SEN without an EHC plan"),
        sen_primary_need == "Total",
    ) |>
    mutate(
        sen_status = case_when(
            sen_status == "Education, Health and Care plans" ~ "ehcp", 
            sen_status == "SEN support / SEN without an EHC plan" ~ "sen_support", 
        ),
      code_urn = combine_yorkshire_NE_regions(case_when(
        geographic_level == "Local authority" ~ new_la_code,
        geographic_level == "Regional" ~ region_code,
        geographic_level == "National" ~ country_code,
      )),
      age_5_and_under = rowSums(across(c("age_2_and_under", "age_3", "age_4", "age_5"), ~ as.integer(.))), # summing under 2 to 5
    ) |>
    select(
        code_urn, sen_status, number_of_pupils,
        age_2_and_under, age_3, age_4, age_5, age_5_and_under,
    ) |>
    group_by(code_urn, sen_status) |>
    summarise(
        across(c("number_of_pupils", starts_with("age_")), sum)
    ) 

    # creating a total column that is ehcp and sen support summed
    sen_agegroup_with_totals <- sen_ey_age_data_area_dfe |>
        filter(sen_status %in% c("sen_support", "ehcp")) |>
        group_by(code_urn) |>
        summarise(across(where(is.numeric), \(x) sum(x, na.rm = TRUE)), .groups = "drop") |>
        mutate(sen_status = "total") |>
        bind_rows(sen_ey_age_data_area_dfe) |>
        arrange(code_urn, match(sen_status, c("sen_support", "ehcp", "total")))

    # get populations data from staging database
    ey_populations_data <- get_population_data()

    # joined with the population estimates
    sen_agegroup_joined <- left_join(
        sen_agegroup_with_totals,
        ey_populations_data,
        by = c("code_urn" = "area_code")
        ) 

    # do some manipulation to get the population percent
    # percent is number age group / total population of age group
    sen_agegroup_percent <- sen_agegroup_joined |>
    mutate(
        age_2_and_under_percent = if_else(
            sen_status %in% c("ehcp", "sen_support", "total"),
            (age_2_and_under / (age_0_population + age_1_population + age_2_population)) * 100,
            NA_real_
        ),
        age_3_percent = if_else(
            sen_status %in% c("ehcp", "sen_support", "total"),
            (age_3 / age_3_population) * 100,
            NA_real_
        ),
        age_4_percent = if_else(
            sen_status %in% c("ehcp", "sen_support", "total"),
            (age_4 / age_4_population) * 100,
            NA_real_
        ),
        age_5_percent = if_else(
            sen_status %in% c("ehcp", "sen_support", "total"),
            (age_5 / age_5_population) * 100,
            NA_real_
        ),
        age_5_and_under_percent = if_else(
            sen_status %in% c("ehcp", "sen_support", "total"),
            (age_5_and_under / (age_0_population + age_1_population + age_2_population +
                                age_3_population + age_4_population + age_5_population)) * 100,
            NA_real_
        ),
        age_2_and_under_percent = round_half_up(age_2_and_under_percent, 5),
        age_3_percent = round_half_up(age_3_percent, 5),
        age_4_percent = round_half_up(age_4_percent, 5),
        age_5_percent = round_half_up(age_5_percent, 5),
        age_5_and_under_percent = round_half_up(age_5_and_under_percent, 5),
        ) |>
        select(code_urn, sen_status, number_of_pupils, age_2_and_under, age_3, age_4, 
            age_5, age_5_and_under, age_2_and_under_percent, age_3_percent, age_4_percent,
            age_5_percent, age_5_and_under_percent)         

    # pivot wider    
    sen_age_wider <- sen_agegroup_percent |>
        pivot_wider(
        names_from = "sen_status",
        values_from = c(starts_with("age_"), ends_with("_percent")),
        values_fill = 0
    ) |>
    group_by(code_urn) |>
    summarise(
        across(c("number_of_pupils", starts_with("age_"), ends_with("_percent")),
            \(x) sum(x, na.rm = TRUE))
    ) |> 
    rename(
        age_2_and_under = age_2_and_under_total,
        age_3 = age_3_total,
        age_4 = age_4_total,
        age_5 = age_5_total, 
        age_5_and_under = age_5_and_under_total, 
        age_2_and_under_percent = age_2_and_under_percent_total,
        age_3_percent = age_3_percent_total,
        age_4_percent = age_4_percent_total,
        age_5_percent = age_5_percent_total,
        age_5_and_under_percent = age_5_and_under_percent_total
    ) |>
    select(-number_of_pupils)

    sen_age_wider[is.na(sen_age_wider)] <- -999

    # quick check correct number of rows and no NAs
    if (nrow(sen_age_wider) != N_COUNT) stop("Number of rows is incorrect.")
    if(any(is.na(sen_age_wider))) stop("NA Present in data, check data")

    return(sen_age_wider)
}


prep_ehcp_agegroup_area_download <- function(ehcp_agegroup_dfe) {
    #' Filters the DfE EHC plan data from the
    #' education-health-and-care-plans-in-england data. It also combines
    #' NE and Y&H regions into one. Isles of Scilly had to be manually added as well
    #'
    #' Args:
    #'   ehcp_agegroup_dfe: (data.frame) the data from  `caseload.csv`` file.
    #'
    #' Returns:
    #'   A data.frame with the area codes and EHCP numbers and percentages by age group.
    ehcp_agegroup_dfe <- ehcp_agegroup_dfe |> 
    filter(
        time_period == max(time_period),
        breakdown_topic == "Child or young persons age",
        breakdown %in% c("under 3", "age 3", "age 4", "age 5"),
    ) |>
    mutate(
      code_urn = case_when(
        geographic_level == "Local authority" ~ new_la_code,
        geographic_level == "Regional" ~ region_code,
        geographic_level == "National" ~ country_code,
      ),
      code_urn = combine_yorkshire_NE_regions(code_urn),
      code_urn = case_when(
        code_urn %in% c("E10000023") ~ "E06000065", # north yorkshire
        code_urn %in% c("E10000027") ~ "E06000066", # somerset
        code_urn %in% c("E10000002") ~ "E06000060", # buckinghamshire
        TRUE ~ code_urn
      ),
      ehcplans = as.numeric(case_when(
            ehcplans %in% c("z", "x", "c", "k") ~ NA,
            TRUE ~ ehcplans))
        ) |>
    select(code_urn, breakdown, ehcplans) |>
    group_by(code_urn, breakdown) |>
    summarise(across(c(ehcplans),sum),
                .groups = 'drop'
    ) 
        
    #need to manually add the isles of scilly
    isles_scilly <- data.frame(
        code_urn = "E06000053", 
        breakdown = c("under 3", "age 3", "age 4", "age 5"), 
        ehcplans = NA
    )

    ehcp_agegroup_dfe <- rbind(ehcp_agegroup_dfe, isles_scilly)
    
    # get populations data from staging database
    ey_populations_data <- get_population_data()
        
    # joined with the population estimates
    ehcp_joined <- left_join(
        ehcp_agegroup_dfe,
        ey_populations_data,
        by = c("code_urn" = "area_code")
        ) 
        
    # do some manipulation to get the population percent
    # percent is number age group / total population of age group
    ehcp_percent <- ehcp_joined |>
    mutate(
        pupil_percent = case_when(
            is.na(ehcplans) ~ -999,
            breakdown == "under 3" ~ (ehcplans / (age_0_population + age_1_population + age_2_population)) * 100,
            breakdown == "age 3" ~ (ehcplans / (age_3_population)) * 100,
            breakdown == "age 4" ~ (ehcplans / (age_4_population)) * 100,
            breakdown == "age 5" ~ (ehcplans / (age_5_population)) * 100,
            TRUE ~ NA_real_
        ),
        pupil_percent = round_half_up(pupil_percent, 5),
        ) |>
        rename(number = ehcplans)  

    # pivot wider    
    ehcp_wider <- ehcp_percent |>
        pivot_wider(
        names_from = "breakdown",
        values_from = c(number, pupil_percent),
        values_fill = 0
    ) 
    colnames(ehcp_wider) = gsub(" ", "_", colnames(ehcp_wider))

    # adding sum columns for under 5 total
    ehcp_wider <- ehcp_wider |>
    rowwise() |>
        mutate(
            number_under_5 = sum(number_age_3, number_age_4, number_age_5, number_under_3),
            pupil_percent_under_5 = (sum(number_age_3, number_age_4, number_age_5, number_under_3) / 
                (age_0_population + age_1_population + age_2_population + age_3_population + age_4_population + age_5_population))*100
        ) |>
    ungroup() |>
    select(code_urn, starts_with("number_"), starts_with("pupil_percent_"))

    ehcp_wider[is.na(ehcp_wider)] <- -999

    # quick check correct number of rows and no NAs
    if(any(is.na(ehcp_wider))) stop("NA Present in data, check data")

    return(ehcp_wider)
}



prep_lookedafter_area_download <- function(lookedafter_data_area_dfe, population_type_name) {
    #' Filters the DfE looked after data from the
    #' children looked after data. It also combines
    #' NE and Y&H regions into one.
    #'
    #' Args:
    #'   lookedafter_data_area_dfe: (data.frame) the data from  
    #'      `cla_number_and_rate_per_10k_children.csv` file.
    #'   population_type_name: (chr) string to filter df for necessary data
    #'
    #' Returns:
    #'   A data.frame with the area codes and looked after percentages and counts.
    lookedafter_data_result <- lookedafter_data_area_dfe |>
        slice_max(time_period) |>
        filter(
            population_type == population_type_name,
        ) |>
        mutate(
            code_urn = combine_yorkshire_NE_regions(case_when(
                geographic_level == "Local authority" ~ new_la_code,
                geographic_level == "Regional" ~ region_code,
                geographic_level == "National" ~ country_code,
            )),
            population_estimate = NA_conversion(population_estimate),
            number = NA_conversion(children_count)
        ) |>
        group_by(code_urn) |>
        summarise(
            cla_number = sum(number),
            rate_per_10000 = ifelse(cla_number >= 0, 
                round_half_up(sum(number) / sum(population_estimate) * 10000, 0),
                -999)
        ) |>
    filter(!code_urn %in% c("E13000001", "E13000002", "E10000006", "E10000021"))
    
    if(nrow(lookedafter_data_result) != N_COUNT) stop("Incorrect number of LAs")
    if(any(is.na(lookedafter_data_result))) stop("NAs present in the data")

    return(lookedafter_data_result)
}


prep_lookedafter_agegroup_download <- function(lookedafter_data_ag_dfe) {
    #' Filters the DfE looked after data from the
    #' children looked after data release. aggregates across areas
    #'
    #' Args:
    #'   lookedafter_data_ag_dfe: (data.frame) the data from  `` file.
    #'
    #' Returns:
    #'   A data.frame with the area codes, age group breakdown and lookedafter percentages.

    populations_data <- get_population_data()

    lookedafter_data_ag_dfe <- lookedafter_data_ag_dfe |> 
    slice_max(time_period) |>
    filter(
        characteristic == "Age group",
        breakdown %in% c("Under 1 year", "1 to 4 years", "5 to 9 years", "10 to 15 years", "16 years and over"),
        !(geographic_level == "Regional" & region_name %in% c("Inner London", "Outer London"))
    ) |>
    mutate(number = NA_conversion(children_count),
        code_urn = combine_yorkshire_NE_regions(case_when(
            geographic_level == "Local authority" ~ new_la_code,
            geographic_level == "Regional" ~ region_code,
            geographic_level == "National" ~ country_code,
        ))
    ) |>
    group_by(code_urn, breakdown) |>
    summarise(across(c(number),sum),
                .groups = 'drop'
    ) |>
    filter(!code_urn %in% c("E12000003", "E12000001", "E10000006", "E10000021")) |>
    select(code_urn, breakdown, number)
    
    if(nrow(lookedafter_data_ag_dfe) != 5*N_COUNT) stop("Incorrect number of LAs")
    if(any(is.na(lookedafter_data_ag_dfe))) stop("NAs present in the data")

    # joined with the population estimates
    lookedafter_ag_data_joined <- left_join(
        lookedafter_data_ag_dfe,
        populations_data,
        by = c("code_urn" = "area_code")
    ) 
        
    # do some manipulation to get the population percent
    # percent is number cla of age group / total population of age group
    lookedafter_ag_data_joined <- lookedafter_ag_data_joined |>
    mutate(
        pupil_percent = case_when(
            number == -999 ~ -999,
            breakdown == "Under 1 year" ~ (number / age_0_population) * 100,
            breakdown == c("1 to 4 years") ~ (number / (age_1_population + age_2_population + age_3_population + age_4_population)) * 100,
            breakdown == c("5 to 9 years") ~ (number / (age_5_population + age_6_population + age_7_population + age_8_population + age_9_population)) * 100,
            breakdown == c("10 to 15 years") ~ (number / (age_10_population + age_11_population + age_12_population + age_13_population + age_14_population + age_15_population)) * 100,
            breakdown == c("16 years and over") ~ (number / (age_16_population + age_17_population + age_18_population)) * 100,
            TRUE ~ NA_real_
        ),
        pupil_percent = round_half_up(pupil_percent, 5),
        breakdown = str_replace_all(str_to_lower(breakdown), "[:space:]", "_")
    ) |>
    rename(age_group = breakdown) |>
    select(code_urn, age_group, number, pupil_percent) |>
    pivot_wider(
        names_from = "age_group",
        values_from = c("number", pupil_percent)
    )

    if(nrow(lookedafter_ag_data_joined) != N_COUNT) stop("Incorrect number of LAs")
    if(any(is.na(lookedafter_ag_data_joined))) stop("NAs present in the data")

    return(lookedafter_ag_data_joined)
}


prep_ey_obesity_download <- function(ob_data) {
    #' Filters the NHS obesity data. It also combines
    #' NE and Y&H regions into one.
    #' It adds rows for City and London and Isles of Scilly
    #'
    #' Args:
    #'   ob_data: (data.frame) the data from  `NCMP-2024-2025-academic-year-data-tables_v2.ods` file.
    #'
    #' Returns:
    #'   A data.frame with the area codes and obesity count and percentages (prevalence).
    
    #Add geographic region to regions
    ob_data[c(1:10),"Local authority code"] <- ob_data[c(1:10),"Geographic region code"]
    
    ob_data <- ob_data |>
        select(
            code_urn = `Local authority code`,
            pupil_count = `Overweight and obesity count`,
            #Have to include the breakline in column name as that is how DfE supplied there data
            pupil_percent = `Overweight and obesity combined prevalence,
%`
        ) |>
        mutate(
        code_urn = combine_yorkshire_NE_regions(code_urn)
        ) |>
    group_by(code_urn) |>
    summarise(
        pupil_count = sum(pupil_count, na.rm = FALSE),
        pupil_percent = mean(pupil_percent, na.rm = FALSE),
        .groups = 'drop'
    )

    # need to manually add in city of london and isles of scilly
    extra_LA <- data.frame(code_urn = c("E09000001","E06000053"),
        pupil_count = -999, 
        pupil_percent = -999)
    
    ob_data <- bind_rows(ob_data, extra_LA)

    if(nrow(ob_data) != N_COUNT) stop("Incorrect number of URNs, check data")
    if(any(is.na(ob_data))) stop("NAs present in data")
    
    return(ob_data)
}


prep_ilacs_outcomes <- function(ilacs_data) {
    #' Filters the ilacs outcomes data. It also manually updates the data issues in the Cygnum data
    #' It adds North Northamptonshire's local authority name correctly,
    #' It adds City of London's local authority name correctly
    #' It adds Isles of Scilly latest inspection manually as cygnum is missing published date for the LA, will be changed once the data in Cygnum gets corrected.
    #'
    #' Args:
    #'   ILCAS daily update strored procedure (sp_create_tbl_ILACS_daily) which feeds of [clu7sql1\ssdb].[DATAMART_SOCIAL_CARE].[wme].[vw_SC_LA_all_inspections_snapshot_Daily]
    #'
    #' Returns:
    #'   The most recent inspections with inspection type (ILACS Standard and ILACS Short inspection) for each local authority

    ilacs_data <- ilacs_data |>
    filter(
        (!is.na(published_date) | (URN == '1000070' & event_number == '10266708')), # Added to fix Isles of Scilly missing published date
        is.na(withdrawn_date),
        is.na(flag_do_not_publish), 
        service_type %in% c('ILACS Standard Inspection', 'ILACS Short Inspection')
    ) |>
    select(
        urn = URN,
        inspection_type = service_type,
        local_authority = address_local_authority,
        event_number,
        event_start_date,
        published_date,
        overall_effectiveness = `Overall effectiveness`,
        leadership = `Impact of leaders`,
        safeguarding = `Experiences and progress of children who need help and protection`,
        children_in_care = `Experiences and progress of children in care`,
        care_leavers = `Experiences and progress of care leavers`
    ) |>
    collect() |>
    mutate(
        # Added 'No outcome' when there is no inspection outcome for these sub grade
        overall_effectiveness = if_else(overall_effectiveness == "", "No outcome", overall_effectiveness),
        leadership = if_else(leadership == "", "No outcome", leadership),
        safeguarding = if_else(safeguarding == "", "No outcome", safeguarding),
        children_in_care = if_else(children_in_care == "", "No outcome", children_in_care),
        care_leavers = if_else(care_leavers == "", "No outcome", care_leavers)
    ) |>
    mutate(
        local_authority = case_when(
        urn == '1000001' ~ 'City of London', # Added to fix City of London la name 
        urn == '2637444' ~ 'North Northamptonshire', # Added to fix North Northamptonshire la name 
        TRUE ~ local_authority
        ),
        published_date = case_when(
        urn == '1000070' & event_number == '10266708' ~ as.Date('1900-01-01'), # Added to fix Isles of Scilly missing published date 
        TRUE ~ published_date
        )
    )

    # Filters to keep only the most recent inspections with inspection type (ILACS Standard and ILACS Short inspection) for each local authority
    ilacs_data <- ilacs_data |> 
        group_by(local_authority, inspection_type) |>
        arrange(desc(event_start_date), .by_group = TRUE) |>
        mutate(rn = row_number()) |>
        ungroup() |>
        filter(rn == 1) |>
        select(-rn)

    lookup_data <- get_la_name_ons_codes()
    
    # joined with la name lookup table
    ilacs_data_joined <- left_join(
        ilacs_data,
        lookup_data,
        by = c("local_authority" = "la_name")
    ) |>
    rename(la_code = ons_code)

    return(ilacs_data_joined)
}


prep_ey_oral_download <- function(oral_data) {
    #' Filters the gov uk oral health for 5 year olds data. It also combines
    #' NE and Y&H regions into one.
    #' It adds a -999 flag for suppressed data. 
    #' Calculates the percentage of 5 year olds examined from mid-2022 population estimates included in the dataset
    #'
    #' Args:
    #'   oral_data: (data.frame) the data from `NDEP_for_England_OH_Survey_5yr_2024_Results_v2.0.ods` file.
    #'
    #' Returns:
    #'   A data.frame with the area codes, number examined, percentage examined, and percentage with any sign of decay (`Percentage d3mft>0`).
    

    # Load data
    data_path <- "./data/NDEP_for_England_OH_Survey_5yr_2024_Results_v2.0.ods"
    oral_data_regional <- read_ods(data_path, sheet = 'COUNTRY_and_REGION', skip = 7)
    oral_data_la <- read_ods(data_path, sheet = 'UTLA', skip = 5) # includes national as well


    # sort out regional data
    oral_data_regional <- oral_data_regional %>% 
        rename(
            code_urn = `Region code`,
            examined = `Examined`,
            pupil_percent = `Percentage d3mft>0`
            ) %>%
        mutate(
        code_urn = case_when(
            code_urn %in% c("E12000003", "E12000001") ~ "E12000099",
            TRUE ~ code_urn
        ),
        percent_examined = round((examined / `5 year old population estimate (mid 2022)`) *100, 2)
        ) %>%
        group_by(code_urn) %>%
        summarise(
            pupil_percent = mean(pupil_percent, na.rm = TRUE),
            examined = sum(examined, na.rm = TRUE),
            percent_examined = mean(percent_examined, na.rm = TRUE),
            .groups = 'drop'
        ) %>%
        select(
        code_urn, examined, percent_examined, pupil_percent
        ) 

    # sort out la data
    oral_data_la <- oral_data_la %>% 
        rename(
            code_urn = `Upper tier LA code`,
            examined = `Examined`,
            pupil_percent = `Percentage d3mft>0`
            ) %>% 
        mutate(across(everything(), ~ {
        x <- as.character(.)
        x[x == "c"] <- -999
        type.convert(x, as.is = TRUE)  # Convert back to numeric
        }),
        percent_examined = ifelse(
        examined == -999,
        -999,  # if data is suppressed dont calc the percentage leave as -999 flag
        round((examined / `5 year old population estimate (mid 2022)`) * 100, 2)
        )) %>%
        select(
        code_urn, examined, percent_examined, pupil_percent
        )

    # join tables together
    oral_data <- rbind(oral_data_regional,oral_data_la)
}


prep_attendance_weekly <- function(dfe_weekly_attendance_data, time_id) {
    #' Filters the DfE data on pupil attendance. 
    #' It also combines NE and Y&H regions into one.
    #'
    #' Args:
    #'   dfe_weekly_attendance_data: (data.frame) data for weekly attendance downloaded from the DfE.
    #'   time_identifier: (integer, character) the number of the week to extract (typically the most recent week) or the name of the term. 
    #'
    #' Returns:
    #'   A data.frame with the area codes, time identifiers and attendance percentages for each phase.


    filtered_attendance <-
        dfe_weekly_attendance_data |>
        filter(
            time_period == max(time_period),
            !education_phase %in% c("Total"),
            if_any(
                any_of("free_school_meals_indicator"),
                \(x) x == "FSM eligible"
            )
        ) 
    
    # need to filter to get max week number for max year
    if (time_id == "Weekly") {
        time_id <- max(as.numeric(sub("Week ", "", filtered_attendance$time_identifier)))
    }

    # append Week to the week identifier
    if (is.numeric(time_id)) {
        time_id <- paste("Week", time_id)
    }
        
    filtered_attendance <-
        filtered_attendance |>
        filter( 
            time_identifier == time_id
        ) |>
        mutate(
            across(
                c(attendance_perc, overall_attendance, possible_sessions),
                \(x) {
                    as.numeric(
                        ifelse(!grepl("^[0-9.]+$", x), -999, x)
                    )
                }
            )
        )

    neyh_attendance <-
        filtered_attendance |>
        filter(
            geographic_level == "Regional",
            region_code %in% c("E12000001", "E12000003")
        ) |>
        group_by(education_phase, geographic_level, time_period, time_identifier) |>
        summarise(
            region_code = "E12000099",
            attendance_perc = sum(overall_attendance) / sum(possible_sessions) * 100
        )

    filtered_attendance |>
    bind_rows(neyh_attendance) |>
    ungroup() |>
    mutate(
        code_urn = case_when(
            geographic_level == "Local authority" ~ new_la_code,
            geographic_level == "Regional" ~ region_code,
            geographic_level == "National" ~ country_code
        ),
        attendance_perc = round_half_up(attendance_perc, 5)
    ) |>
    select(
        code_urn,
        time_period,
        time_identifier,
        education_phase,
        attendance_perc
    ) |>
    pivot_wider(
        names_from = education_phase,
        names_glue = "{education_phase}_attendance_perc",
        values_from = attendance_perc,
    ) |>
    mutate(
        across(
            ends_with("_perc"),
            \(x) {
                case_when(
                    is.na(x) ~ -999,
                    TRUE ~ x
                )
            }
        )
    ) |>
    rename_with(str_to_lower)
}


prep_attendance_sen <- function(dfe_attendance_data, time_identifier) {
    #' Prepares SEN data to be passed to prep_attendance_weekly.
    #'
    #' Args:
    #'   dfe_weekly_attendance_data: (data.frame) data for SEN termly attendance downloaded from the DfE.
    #'   time_identifier: character the term extract. 
    #'
    #' Returns:
    #'   A data.frame with the area codes, time identifiers and attendance percentages for each phase.
    if (!is.character(time_identifier)) {
        stop("`time_identifier` must be one of 'Autumn term', 'Spring term' or 'Summer term'.")
    }
    dfe_attendance_data |>
    filter(
        sen %in% c("EHC plan", "SEN support")
    ) |>
    group_by(
        time_period, time_identifier,
        geographic_level, country_code, region_code, new_la_code,
        education_phase
    ) |>
    summarise(
        across(
        c(overall_attendance, possible_sessions),
        \(x) sum(as.numeric(x))
        ),
        attendance_perc = overall_attendance / possible_sessions * 100
    ) |>
    prep_attendance_weekly(time_identifier)
}


prep_fsm_sen_attendance <- function(fsm_data, sen_data, term_name) {
    #' Loads and filters the termly attendance data for FSM and SEN. Also
    #' combines NE and YH regions into one value. Returns the percentage for
    #' each phase.
    #'
    #' Args:
    #'   fsm_data, sen_data: (data.frame) the data loaded from the DfE download.
    #'   term_name: (character) the name of the term to load/filter to.
    #' 
    #' Returns:
    #'   A data.frame with the area codes, time identifiers and attendance
    #'   percentages for each phase.
    fsm_attendance <-
        fsm_data |>
        prep_attendance_weekly(term_name) |>
        rename_with(
            .cols = ends_with("perc"),
            \(x) paste0(x, "_fsm")
        )

    sen_attendance <-
        sen_data |>
        prep_attendance_sen(term_name) |>
        rename_with(
            .cols = ends_with("perc"),
            \(x) paste0(x, "_sen")
        )
    
    fsm_attendance |>
        left_join(
            sen_attendance,
            by=c("code_urn", "time_period", "time_identifier")
        ) |>
        select(code_urn, time_period, time_identifier, primary_attendance_perc_fsm, secondary_attendance_perc_fsm, special_attendance_perc_fsm, primary_attendance_perc_sen, secondary_attendance_perc_sen, special_attendance_perc_sen)
}


attainment_filter_columns <- function(dfe_data) {
    #' Filters attainment data from the DfE characteristics download to include
    #' data for total, FSM, EAL, SEN and EHCP in the most recent year.
    #'
    #' Args:
    #'   dfe_data: (data.frame) the characteristics data downlaoded from the
    #'     DfE.
    #'
    #' Returns:
    #'   A data.frame with the records filtered to the most recent year.
    dfe_data |>
        slice_max(time_period) |>
        filter(
            sex == "Total",
            breakdown_topic %in% c("All pupils", "First language", "Free school meal status", "SEN status", "School type"),
            breakdown %in% c("Total", "FSM eligible", "Known or believed to be other than English", "SEN support", "EHC plan", "All SEN")
        ) |>
        mutate(
            code_urn = case_when(
                geographic_level == "Local authority" ~ new_la_code,
                region_code %in% c("E12000001", "E12000003") ~ "E12000099",
                geographic_level == "Regional" ~ region_code,
                geographic_level == "National" ~ country_code,
            ),
            breakdown = factor(
                breakdown,
                levels = c("Total", "FSM eligible", "Known or believed to be other than English", "SEN support", "EHC plan", "All SEN"),
                labels = c("total", "fsm", "eal", "sen", "ehcp", "all_sen")
            ),
            across(starts_with("t_"), as.numeric)
        )
}

arrange_key_stage_2_data <- function(dfe_data) {
    #' Processes and aggregates the DfE data for key stage 2 Reading, Writing, and Maths attainment.
    #' Filters the data to include only relevant characteristics, calculates expected and higher standard 
    #' pupil counts, and pivots the data into a wider format for further analysis.
    #'
    #' Args:
    #'   dfe_data: (data.frame) The DfE data containing information on pupils, their characteristics, 
    #'             and attainment levels in Reading, Writing, and Maths.
    #'
    #' Returns:
    #'   A wide data.frame with the following columns:
    #'   - Code URN: Local authority, regional, or national code
    #'   - Breakdown of characteristics (e.g., FSM, EAL, SEN, etc.)
    #'   - Pupil counts for expected and higher standards in RWM
    #'   - Percentages of pupils meeting expected and higher standards in RWM
    #'   Missing values are replaced by -999 for easier identification in the final table.
    dfe_data <- dfe_data |> 
        slice_max(time_period) |>
        filter(sex == 'Total',
            subject == 'Reading, writing and maths',
            disadvantage_status == 'Total',
            ethnicity_major == 'Total',
            ethnicity_minor == 'Total') |>
        mutate(
            expected_standard_pupil_count = as.numeric(expected_standard_pupil_count),
            higher_standard_pupil_count   = as.numeric(higher_standard_pupil_count),
            eligible_pupil_count          = as.numeric(eligible_pupil_count),
            breakdown = case_when(
                fsm_status == "FSM eligible" ~ "fsm",
                first_language == "Known or believed to be other than English" ~ "eal",
                sen_provision == "SEN support / SEN without an EHC plan" ~ "sen",
                sen_provision == "Education, health and care plan" ~ "ehcp",
                sen_provision == "All SEN provision" ~ "all_sen",
                fsm_status == "Total" & first_language == "Total" & sen_provision == "Total" ~ "total",
                TRUE ~ NA_character_
            ),
            code_urn = case_when(
                geographic_level == "Local authority" ~ new_la_code,
                geographic_level == "Regional" ~ region_code,
                geographic_level == "National" ~ country_code,
            ),
            code_urn = combine_yorkshire_NE_regions(code_urn)
            ) |>
        group_by(code_urn, breakdown) |>
        summarise(
            pupils_rwm_met_expected_standard = sum(expected_standard_pupil_count),
            pupils_rwm_met_higher_standard = sum(higher_standard_pupil_count),
            percent_rwm_met_expected_standard =
                round_half_up(
                    sum(expected_standard_pupil_count) / sum(eligible_pupil_count) * 100,
                    5
                ),
            percent_rwm_met_higher_standard =
                round_half_up(
                    sum(higher_standard_pupil_count) / sum(eligible_pupil_count) * 100,
                    5
                )
        ) |> 
        filter(!is.na(breakdown))

    wide_table <- dfe_data |>
        pivot_wider(
            names_from = breakdown,
            values_from = c("pupils_rwm_met_expected_standard", "pupils_rwm_met_higher_standard", "percent_rwm_met_expected_standard", "percent_rwm_met_higher_standard"),
            names_glue = "{breakdown}_{.value}"
        ) |>
        mutate(
            across(
                ends_with("standard"),
                \(x) {
                    case_when(
                        is.na(x) ~ -999,
                        TRUE ~ x
                    )
                }
            )
        )
        
    return(wide_table)
}


arrange_multiplication_tables_data <- function(dfe_data) {
    #' Groups and reshapes the multiplication tables check data by breakdown categories such as FSM, EAL, SEN, 
    #' and calculates the number and percentage of pupils who scored 25 (full) marks in the test.
    #'
    #' Args:
    #'   dfe_data: (data.frame) A dataframe containing multiplication tables check data from the DfE.
    #'
    #' Returns:
    #'   A wide data.frame with multiplication attainment numbers and percentages for scoring 25 (full) marks,
    #'   segmented by FSM, EAL, SEN, EHCP, and all SEN categories.
    #'
    #' Details:
    #'   - Filters the data to include only the latest time period and for total categories (e.g., sex, ethnicity, disadvantage).
    #'   - Calculates the number of pupils who scored 25 marks and the percentage of pupils who met this criterion.
    #'   - Breakdowns are based on FSM status, first language, and SEN provision (SEN support, EHCP, etc.).
    #'   - Reshapes the data to a wide format with separate columns for each breakdown category and metric.
    #'   - Replaces missing values with -999 for numeric columns.
    dfe_data |>
        # Latest time period only
        slice_max(time_period) |>
        filter(
            sex == "Total",
            ethnicity_major == "Total",
            disadvantage_status == "Total",
        ) |>
        mutate(
            code_urn = case_when(
                geographic_level == "Local authority" ~ new_la_code,
                geographic_level == "Regional" ~ region_code,
                geographic_level == "National" ~ country_code,
            ),
            code_urn = combine_yorkshire_NE_regions(code_urn),
            eligible_pupil_count = as.numeric(eligible_pupil_count),
            mtc_score_25_pupil_count = as.numeric(mtc_score_25_pupil_count),
            breakdown = make_breakdown(fsm_status, first_language, sen_provision) 
        ) |>
        filter(
            !is.na(code_urn),
            !is.na(breakdown)
        ) |>
        group_by(code_urn, breakdown) |>
        summarise(
            pupils_mtc_scored_25 = {
                x <- mtc_score_25_pupil_count
                if (all(is.na(x))) NA_real_ else sum(x, na.rm = TRUE)
            },
            percent_mtc_scored_25 = {
                den <- sum(eligible_pupil_count, na.rm = TRUE)
                if (den > 0 && !all(is.na(mtc_score_25_pupil_count))) {
                    round_half_up(pupils_mtc_scored_25 / den * 100, 5)
                } else {
                    NA_real_
                }
            },
            .groups = "drop"
        ) |>
        pivot_wider (
            names_from = breakdown,
            values_from = c(pupils_mtc_scored_25, percent_mtc_scored_25),
            names_glue = "{breakdown}_{.value}"
        ) |>
        mutate(
            across(
                where(is.numeric),
                ~ if_else(is.na(.x), -999, .x)
            )
        ) |>
        select(
            code_urn,
            fsm_pupils_mtc_scored_25,
            total_pupils_mtc_scored_25,
            eal_pupils_mtc_scored_25,
            sen_pupils_mtc_scored_25,
            ehcp_pupils_mtc_scored_25,
            all_sen_pupils_mtc_scored_25,
            total_percent_mtc_scored_25,
            fsm_percent_mtc_scored_25,
            eal_percent_mtc_scored_25,
            sen_percent_mtc_scored_25,
            ehcp_percent_mtc_scored_25,
            all_sen_percent_mtc_scored_25
        )
}


arrange_phonics_data <- function(dfe_data) {
    #' Filters, groups, and reshapes the phonics data for Year 1 pupils, calculating the number 
    #' of pupils who met the expected standard and their corresponding percentages, segmented 
    #' by different characteristics such as FSM, EAL, SEN, and others.
    #'
    #' Args:
    #'   dfe_data: (data.frame) A dataframe containing pupil-level phonics data from the DfE.
    #'
    #' Returns:
    #'   A wide data.frame with the number of pupils who met the expected phonics standard
    #'   and the corresponding percentages for each characteristic breakdown (e.g., FSM, EAL, SEN).
    #'
    #' Details:
    #'   - Filters the data for Year 1 pupils and specific categories (e.g., sex, disadvantage status).
    #'   - Aggregates pupil counts for each characteristic breakdown, including FSM eligible, EAL, SEN, and others.
    #'   - Calculates the percentage of pupils who met the expected standard in phonics for each breakdown.
    #'   - Reshapes the data to wide format, with columns for each characteristic and the associated metrics.
    dfe_data |> 
        slice_max(time_period) |>
        filter(sex == 'Total',
            disadvantage_status == 'Total',
            ethnicity_major == 'Total',
            ethnicity_minor == 'Total',
            year_group == 'Year 1'
            ) |>
        mutate(
            expected_standard_pupil_count = as.numeric(expected_standard_pupil_count),
            eligible_pupil_count          = as.numeric(eligible_pupil_count),
            breakdown = case_when(
                fsm_status == "FSM eligible" ~ "fsm",
                first_language == "Known or believed to be other than English" ~ "eal",
                sen_provision == "SEN support / SEN without an EHC plan" ~ "sen",
                sen_provision == "Education, health and care plan" ~ "ehcp",
                sen_provision == "All SEN provision" ~ "all_sen",
                fsm_status == "Total" & first_language == "Total" & sen_provision == "Total" ~ "total",
                TRUE ~ NA_character_
            ),
            code_urn = case_when(
                geographic_level == "Local authority" ~ new_la_code,
                geographic_level == "Regional" ~ region_code,
                geographic_level == "National" ~ country_code,
            ),
            code_urn = combine_yorkshire_NE_regions(code_urn)
            ) |>
        group_by(code_urn, breakdown) |>
        summarise(
            pupils_phonics_y1_met_expected_standard = sum(expected_standard_pupil_count),
            percent_phonics_y1_met_expected_standard =
                round_half_up(
                    sum(expected_standard_pupil_count) / sum(eligible_pupil_count) * 100,
                    5
                )
        ) |> 
        filter(!is.na(breakdown)) |>
        pivot_wider(
            names_from = breakdown,
            values_from = c("pupils_phonics_y1_met_expected_standard", "percent_phonics_y1_met_expected_standard"),
            names_glue = "{breakdown}_{.value}"
        ) |>
        mutate(
            across(
                ends_with("standard"),
                \(x) {
                    case_when(
                        is.na(x) ~ -999,
                        TRUE ~ x
                    )
                }
            )
        )
}


arrange_key_stage_4_data <- function(dfe_data) {
#' Groups and reshapes Key Stage 4 data for Attainment 8 scores by breakdown categories such as FSM and SEN provision.
    #'
    #' Args:
    #'   dfe_data: (data.frame) The Key Stage 4 characteristic data downloaded from the DfE, which includes
    #'             pupil counts and Attainment 8 scores, segmented by various categories like FSM, SEN, and others.
    #'
    #' Returns:
    #'   A wide data.frame with the total number of pupils and average Attainment 8 scores for each breakdown category
    #'   (e.g., total, FSM, EHC plan, School SEN support, All SEN provision).
    #'
    #' Details:
    #'   - Filters the data to include only the most recent time period and specific categories such as FSM, SEN provision,
    #'     and total categories (e.g., sex, ethnicity, disadvantage).
    #'   - Calculates the total number of pupils and the average Attainment 8 score for each breakdown category.
    #'   - Reshapes the data to a wide format with columns for each breakdown category and corresponding statistics (e.g., pupil count and average Attainment 8).
    #'   - Missing values for Attainment 8 scores are replaced with `-999` to indicate missing data.
    dfe_data |>
        slice_max(time_period) |>
        filter(
            breakdown_topic %in% c("Total", "FSM status", "SEN provision"),
            sex == "Total",
            ethnicity_major == "Total",
            fsm_status %in% c("FSM eligible", "Total"),
            sen_provision %in% c("Total", "SEN support / SEN without an EHC plan", "Education, health and care plan", "All SEN provision"),
            disadvantage_status == "Total",
            first_language == "Total"
        ) |>
        mutate(
            code_urn = case_when(
                geographic_level == "Local authority" ~ new_la_code,
                geographic_level == "Regional" ~ region_code,
                geographic_level == "National" ~ country_code
            ),
            code_urn = combine_yorkshire_NE_regions(code_urn),
            breakdown_topic = case_when(
                breakdown_topic %in% c("FSM status", "Total") ~ breakdown_topic,
                sen_provision == "Education, health and care plan" ~ "EHC plan",
                sen_provision == "SEN support / SEN without an EHC plan" ~ "School SEN support",
                sen_provision == "All SEN provision" ~ "All SEN provision",
                TRUE ~ breakdown_topic
            ),
            breakdown_topic = factor(
                breakdown_topic,
                levels = c("Total", "FSM status", "EHC plan", "School SEN support", "All SEN provision"),
                labels = c("total", "fsm", "ehcp", "sen", "all_sen")
            ),
            across(c("pupil_count", "attainment8_sum"), as.numeric)
        ) |>
        select(
            code_urn,
            breakdown_topic,
            pupil_count,
            attainment8_sum
        ) |>
        group_by(code_urn, breakdown_topic) |>
        summarise(
            pupils_attainment8 = sum(pupil_count, na.rm = TRUE),
            avg_attainment8 =
                round_half_up(sum(attainment8_sum, na.rm = TRUE) / sum(pupil_count, na.rm = TRUE), 5),
            .groups = "drop"
        ) |>
        pivot_wider(
            names_from = breakdown_topic,
            values_from = c("pupils_attainment8", "avg_attainment8"),
            names_glue = "{breakdown_topic}_{.value}"
        ) |>
        mutate(
            across(
                ends_with("attainment8"),
                \(x) case_when(is.na(x) ~ -999, TRUE ~ x)
            )
        )
}


prep_cross_border_movement_data <- function(cbm_data) {
    #' Loads and filters the cross border movement data. Also
    #' combines NE and YH regions into one value. Returns the percentage for
    #' each phase.
    #'
    #' Args:
    #'   cbm_data: (data.frame) the data loaded from the DfE download.
    #' 
    #' Returns:
    #'   A data.frame with the area codes number of pupils and 
    #'   percentages for each phase.
    cbm_filtered <- cbm_data |>
        filter(
            time_period == max(time_period),
            boarder == "Total",
            ncyear == "Total",
        ) |>
        mutate(
            code_urn = case_when(
                geographic_level == "Local authority" ~ new_la_code,
                geographic_level == "Regional" ~ region_code,
                geographic_level == "National" ~ country_code,
            ),
            code_urn = combine_yorkshire_NE_regions(code_urn),
            `phase-type_grouping` = factor(
                `phase-type_grouping`,
                levels = c("Primary", "Secondary", "Special School"),
                labels = c("primary", "secondary", "special_school")
            )
        ) |>
        group_by(code_urn, `phase-type_grouping`) |>
        summarise(
            outside_la = sum(school_outside_la),
            outside_la_percent = round_half_up(sum(school_outside_la) / sum(resident_headcount) * 100, 5)
        ) |>
        pivot_wider( 
            names_from = "phase-type_grouping", 
            values_from = c("outside_la", "outside_la_percent"),
            names_glue = "{`phase-type_grouping`}_{.value}"
        ) |>
        mutate(
            across(
                ends_with(c("_outside_la", "_percent")),
                \(x) {
                    case_when(
                        is.na(x) ~ -999,
                        TRUE ~ x
                    )
                }
            )
        ) |>
        filter(!code_urn %in% c("z"))

        if(nrow(cbm_filtered) != N_COUNT) stop("Incorrect number of URNs present")
        if(any(is.na(cbm_filtered))) stop("NAs Present in data")

        return(cbm_filtered)
}


prep_exclusions_suspensions_data <- function(exclsus_data) {
    #' Loads and filters the exclusions and suspensions data. Also
    #' combines NE and YH regions into one value. Returns the percentage for
    #' each phase for each cohort.
    #'
    #' Args:
    #'   exclsus_data: (data.frame) the data loaded from the DfE download.
    #' 
    #' Returns:
    #'   A data.frame with the area codes number of pupils and 
    #'   percentages for each phase. 
    exclsus_data_filtered <- exclsus_data |>
    slice_max(time_period) |>
    filter(
        education_phase != "Total",
        characteristic %in% c("Total", "FSM - Eligible", "SEN support", "EHC plan")
    ) |>
    mutate(
      characteristic = ifelse(characteristic %in% c("SEN support","EHC plan"), 
            "SEN provision - combined", characteristic),
      code_urn = case_when(
        geographic_level == "Local authority" ~ new_la_code,
        geographic_level == "Regional" ~ region_code,
        geographic_level == "National" ~ country_code,
      ),
      code_urn = combine_yorkshire_NE_regions(code_urn)
    ) |>
    group_by(code_urn, education_phase, characteristic) |>
    summarise(
      perm_excl = sum(perm_excl),
      suspension =sum(suspension),
      one_plus_susp = sum(one_plus_susp),
      perm_excl_rate = round_half_up(sum(perm_excl) / sum(headcount) * 100, 5),
      susp_rate = round_half_up(sum(suspension) / sum(headcount) * 100, 5),
      one_plus_susp_rate = round_half_up(sum(one_plus_susp) / sum(headcount) * 100, 5),
      .groups = "drop"
    ) |>
    mutate(
        education_phase = factor(
            education_phase,
            levels = c("State-funded primary", "State-funded secondary", "State-funded special"),
            labels = c("primary", "secondary", "special")
        ),
        characteristic = factor(
            characteristic,
            levels = c("Total", "FSM - Eligible", "SEN provision - combined", "EHC plan"),
            labels = c("total", "fsm", "sen", "ehcp")
        )
    ) |>
    pivot_wider(
        names_from = c("education_phase", "characteristic"),
        values_from = c("perm_excl", "perm_excl_rate","suspension", "susp_rate", "one_plus_susp", "one_plus_susp_rate"),
        names_glue = "{education_phase}_{characteristic}_{.value}"
    ) |>
    mutate(
        across(
            ends_with(c("_excl", "suspension", "_rate", "_susp")),
            \(x) {
                case_when(
                    is.na(x) ~ -999,
                    TRUE ~ x
                )
            }
        )
    )

    if(nrow(exclsus_data_filtered) != N_COUNT) stop("Wrong number of URNs")
    if(any(is.na(exclsus_data_filtered))) stop("NAs present in the data")

    return(exclsus_data_filtered)
 }


data_sources_update <- function(publication_identifier, card_title, publication_name, publisher, publication_url, publication_date, update_time, description_of_publication, geographies) {
    #' Updates data sources table
    #' If the record already exists then update the update date and publication date
    #' Can update any of the other field as well . If the record doesnt exist it creates the record
    #' 
    #' Inputs:
    #'     The variables for the table
    #'          - publication_identifier: a unique key for the publication
    #'          - card_title: The name for the card which will appear on the data source page
    #'          - publication_name`: The full name of the publication (this will appear as the clickable link)
    #'          - publisher: The full name of the publisher
    #'          - publication_url: The URL linking to the general publication page (not to a specific year)
    #'          - publication_date: The date the publication was published, as a string in the format %d %B %Y (e.g. "04 August 2025").
    #'          - description_of_publication: A short description of what the publication is
    #'          - geographies: The geographies covered in the dataset
    #' 
    #' Outputs:
    #'     None but saves the table to SQL
    #'        

    # get data sources from staging database
    ai_staging_db <- dbConnect(
        odbc::odbc(),
        "daisy",
        database = "area_insights_staging",
        driver = "ODBC Driver 17 for SQL Server"
    )
    
    data_sources <-
        tbl(
            ai_staging_db,
            in_schema(sql("dbo"), "_data_sources")
        ) |>
            collect() |>
        mutate(update_date = lubridate::force_tz(update_date, tzone = "Europe/London"))


    if (any(data_sources$publication_identifier == publication_identifier)) {
        data_sources$card_title[data_sources$publication_identifier == publication_identifier] <- card_title
        data_sources$publication_name[data_sources$publication_identifier == publication_identifier] <- publication_name
        data_sources$publisher[data_sources$publication_identifier == publication_identifier] <- publisher
        data_sources$publication_url[data_sources$publication_identifier == publication_identifier] <- publication_url
        data_sources$publication_date[data_sources$publication_identifier == publication_identifier] <- publication_date
        data_sources$update_date[data_sources$publication_identifier == publication_identifier] <- update_date
        data_sources$description_of_publication[data_sources$publication_identifier == publication_identifier] <- description_of_publication
        data_sources$geographies[data_sources$publication_identifier == publication_identifier] <- geographies
    } else {
        new_row <- data.frame(
        publication_identifier = publication_identifier, 
        card_title = card_title,
        publication_name = publication_name,
        publisher = publisher, 
        publication_url = publication_url,
        publication_date = publication_date,
        update_date = update_date,
        description_of_publication = description_of_publication,
        geographies = geographies
        )
        data_sources <- data_sources |> 
        add_row(new_row)
    }

    # write to data sources table
    dbWriteTable(ai_staging_db, "_data_sources", data_sources, overwrite = TRUE)
}


prep_jtai_data <- function(jtai_datamart_db) {
    #' Gets data from social care datamart
    #'
    #' Inputs:
    #'   Daily Social care LA inspections data 
    #'   Common LA names and ONS codes
    #'
    #' Outputs:
    #'   Filters jtai data that can be shown in the LA page including Published date 

  # Filter and prepare JTAI data
  filtered_jtai <- jtai_datamart_db |>
    filter(
      !is.na(published_date),
      is.na(withdrawn_date),
      is.na(flag_do_not_publish),
      service_type == "Joint Targeted Area Inspection"
    ) |>
    select(
      urn =URN,
      local_authority = address_local_authority,
      event_number,
      event_start_date,
      published_date,
      visit_theme = `Visit Theme`
    ) |>
    collect() |>
    mutate(
      visit_theme = if_else(
        is.na(visit_theme) | visit_theme == "", "No theme", visit_theme
      )
    )

  # Load LA name to ONS code lookup table
  lookup_data <- get_la_name_ons_codes()

  # Join with lookup and select final columns
  jtai_data_joined <- filtered_jtai |>
    left_join(lookup_data, by = c("local_authority" = "la_name")) |>
    select(
      urn,
      local_authority,
      event_number,
      event_start_date,
      published_date,
      visit_theme,
      la_code = ons_code
    )

  return(jtai_data_joined)
}

prep_fes_neet_download <- function(fes_neet){
    #' Data is sourced from https://www.gov.uk/government/publications/neet-and-participation-local-authority-figures 
    #' using the FES NEET guidance https://ofsted365.sharepoint.com/:w:/r/sites/TM-AreaInsights/_layouts/15/Doc.aspx?sourcedoc=%7B3C63BF6A-BBF3-46E3-AC68-711BC18D77E4%7D&file=FES%20NEET%20data.docx&action=default&mobileredirect=true
    
    #' Args:
    #'   Data from NEET and participation local authority figures
    
    #' Returns:
    #'   Filters FES NEET data sorted by LA and national level with combined NE and YH region
    
    # Step 1: Filter relevant records
    fes_neet_filtered <- fes_neet |>
    filter(
      time_period == max(time_period, na.rm = TRUE),
      Age == "16-17",
      Characteristic_grouping == "Total",
      Characteristic == "Total"
    ) |>
    mutate(across(c(new_la_code, region_code, country_code), ~na_if(as.character(.), "")),
           ons_code = coalesce(new_la_code, region_code, country_code)) |>
    transmute(
      ons_code,
      number_of_16_to_17_year_olds_known_to_la = as.numeric(avgcohort),
      total_number_neet_or_not_known = as.numeric(avgNEETNK),
      total_number_known_to_be_neet = as.numeric(avgNEET),
      total_number_activity_not_known = as.numeric(avgNK),
      percent_neet_or_not_known = as.numeric(NEETNKprop),
      percent_known_to_be_neet = as.numeric(NEETprop),
      percent_activity_not_known = as.numeric(Notknownprop)
    )
  
    # Step 2: Combine regions E12000003 and E12000001 into E12000099
    combined_region <- fes_neet_filtered |>
      filter(ons_code %in% c("E12000003", "E12000001")) |>
      summarise(
        number_of_16_to_17_year_olds_known_to_la = sum(number_of_16_to_17_year_olds_known_to_la, na.rm = TRUE),
        total_number_neet_or_not_known = sum(total_number_neet_or_not_known, na.rm = TRUE),
        total_number_known_to_be_neet = sum(total_number_known_to_be_neet, na.rm = TRUE),
        total_number_activity_not_known = sum(total_number_activity_not_known, na.rm = TRUE)
        ) |>
        mutate(
        percent_neet_or_not_known = (total_number_neet_or_not_known / number_of_16_to_17_year_olds_known_to_la) * 100,
        percent_known_to_be_neet = (total_number_known_to_be_neet / number_of_16_to_17_year_olds_known_to_la) * 100,
        percent_activity_not_known = (total_number_activity_not_known / number_of_16_to_17_year_olds_known_to_la) * 100,
        ons_code = "E12000099"
        ) 

    # Step 3: Remove original regions and add combined region, then sort
    fes_neet_download <- fes_neet_filtered|> 
        filter(!ons_code %in% c("E12000003", "E12000001")) |>
        bind_rows(combined_region) |>
        arrange(ons_code) |>
        select(ons_code,
            number_of_16_to_17_year_olds_known_to_la,
            total_number_neet_or_not_known,
            total_number_known_to_be_neet,
            total_number_activity_not_known,
            percent_neet_or_not_known,
            percent_known_to_be_neet,
            percent_activity_not_known 
            ) |>
          mutate(across(where(is.numeric), ~round_half_up(., 3)))

  return(fes_neet_download)
}


prep_fes_destinations_download <- function(fes_destinations){
    #' Gets data from Compare school and college performance in England using FES destinations guidance
    #' Changes 'SP' - small percentage to 0 - aligned with FES team guidance
    #' Add missing ONS codes for Cumberland, Westmorlands, City of London, and Isles of Scilly
    #'
    #' Args:
    #'   Download from Compare school and college performance in England
    #'   Gets local authority codes lookup from the area insights staging table
    #'
    #' Returns:
    #'  Filters FES destinations data on the LA and NAT and adds ONS codes.

  # Step 1: Filter and rename columns
  fes_destinations_data <- fes_destinations |>
    filter(RECTYPE %in% c("LA", "NAT"))|>
    select(
      LEA,
      ALL_COHORT,
      ALL_PROGRESSED,
      ALL_APPREN,
      ALL_HE,
      ALL_TOP3RD,
      ALL_HTECH,
      RECTYPE
    ) |>
    rename(
      code_urn = LEA,
      number_of_learners = ALL_COHORT,
      progressing_to_higher_education_or_training = ALL_PROGRESSED,
      higher_apprenticeships = ALL_APPREN,
      degrees_all = ALL_HE,
      degrees_at_top_third_higher_education_institutions = ALL_TOP3RD,
      other_study_at_level_4_or_5 = ALL_HTECH
    ) |>
    mutate(
      code_urn = as.character(code_urn)
    )
  
  # Step 2: Load LA code lookup table from database
  la_codes <- tbl(
            daisy_area_insights_staging, I("dbo._local_authority_codes_lookup")) |>
    collect() |>
    mutate(dfe_code = as.character(dfe_code))
  
  # Step 3: Join on code_urn = dfe_code and assign ons_code
  fes_destinations_data <- fes_destinations_data |>
  left_join(
    la_codes |> 
    select(dfe_code, ons_code),
    by = c("code_urn" = "dfe_code")
    ) |>
    mutate(
    ons_code = case_when(
        RECTYPE == "NAT" ~ "E92000001",
        TRUE ~ coalesce(ons_code, code_urn)
    )
    )
  
  # Step 4: Replace "SP" with 0, remove %, convert to numeric
  fes_destinations_data <- fes_destinations_data |>
    mutate(across(
      c(number_of_learners, 
        progressing_to_higher_education_or_training, 
        higher_apprenticeships, 
        degrees_all, 
        degrees_at_top_third_higher_education_institutions, 
        other_study_at_level_4_or_5),
      ~ case_when(
          toupper(as.character(.)) == "SP" ~ "0",
          TRUE ~ str_remove_all(as.character(.), "%")
        ) |> as.numeric()
    ))
  
  # Step 6: Remove unwanted columns and reorder
  fes_destinations_data <- fes_destinations_data |>
    select(
      ons_code,
      everything(),
      -code_urn,
      -RECTYPE
    )

  # Step 7: Manually add Cumberland, Westmorlands and Isles of Scilly rows
  missing_areas <- tibble(
    ons_code = c("E06000063", "E06000064", "E06000053", "E09000001")
    )

  # Add the columns needed and set to -999
  missing_areas <- missing_areas |>
    mutate(
        number_of_learners = -999,
        progressing_to_higher_education_or_training = -999,
        higher_apprenticeships = -999,
        degrees_all = -999,
        degrees_at_top_third_higher_education_institutions = -999,
        other_study_at_level_4_or_5 = -999
    )
  
  # Combine new rows
  fes_destinations_download <- bind_rows(fes_destinations_data, missing_areas)
  
  return(fes_destinations_download)
}


prep_la_geometry_download <- function(dat, lookup_la) {
    #' Prepare Local Authority GeoJSON and CSV Table
    #'
    #' This function processes a dataset of local authorities (LAs), applies name
    #' standardisation, joins lookup information, and generates both a simplified
    #' GeoJSON geometry and a reduced CSV-style table suitable for downstream
    #' analysis or SQL joins with Ofsted data.
    #' 
    #' Args:
    #'     - dat: A spatial data frame (sf object) containing local authority codes, 
    #'           names and coordinates 
    #'     - lookup_la: A look up table providing region and region codes for LA
    #' 
    #' Returns: 
    #'     - A data frame with LA codes and names with spatial information

    filtered_dat <- dat |>
    st_transform(crs = 4326) |>
    filter(if_any(ends_with("CD"), ~ grepl("^E", .))) |>
    left_join(lookup_la) |>
    select(
        CTYUA23CD, CTYUA23NM,
        LAT, LONG,
        region, region_code
    ) |>
    # Replace some LA names to match those used by Ofsted data for joining in SQL
    mutate(
        CTYUA23NM = str_replace_all(
            CTYUA23NM,
            c(
                "^Bournemouth,.+" = "Bournemouth, Christchurch & Poole",
                "^Bristol,.+" = "Bristol",
                ".+Durham$" = "Durham",
                "^Herefordshire,.+" = "Herefordshire",
                "^(Kingston upon Hull),.+" = "\\1",
                "Southend-on-Sea" = "Southend on Sea",
                "St. Helens" = "St Helens"
            )
        )
    ) |>
    # st_set_precision sets the 'rounding' of the coordinates and reduces the
    # amount of numbers (data) sent.
    # '1e4' rounds to 4 decimal places, which equates to about 10 m precision in
    # EPSG 4326.
    st_set_precision(1e4) |>
    st_make_valid()
    
    if(nrow(filtered_dat) != LA_COUNT) stop("Missing LA present in data")
    if(any(is.na(filtered_dat))) stop("NAs present, check data")

    # 3. Write the file to GeoJSON with reduced precision
    # You will need to delete any existing files called "outfile.geojson"
    filtered_dat |>
        select(CTYUA23CD, CTYUA23NM) |>
        write_sf("outfile.geojson", delete_dsn = TRUE)

    # 4. Reduce data table
    csv_table <-
        filtered_dat |>
        select(
        CTYUA23CD, CTYUA23NM,
            centre_lat = LAT,
            centre_lon = LONG,
            within_region = region,
            within_region_code = region_code
        ) |>
        rename_with(
            \(x) {
                case_when(
                    grepl("CD$", x) ~ "region_code",
                    grepl("NM$", x) ~ "name",
                    TRUE ~ x
                )
            }
        ) |>
        st_drop_geometry()
    if (any(is.na(csv_table$within_region))) stop("Some regions aren't matched: check the join.")

    # 5. Read in GeoJSON lines and join to table
    myjson <- readLines("outfile.geojson")

    # The range in the GeoJSON starts at the first 'feature' and continues until the last 'feature'.
    json_range <- nrow(csv_table) + 5
    csv_table$geometry <- gsub(",$", "", myjson[6:json_range])

    return(csv_table)
}


prep_ehe_data_download <- function(ehe_data) {
    #' This function prepares Electively Home Educated children (ehe)
    #' to be uploaded to the area insights data base. 
    #' 
    #' This function removes inner and outer London URNs. Recodes NAs
    #' as -999
    #' 
    #' Args:
    #'   - ehe_data: A data frame consisting of data downloaded from DfE. 
    #' 
    #' Return: 
    #'   - A data frame of prepared data for upload to data base. Colomns
    #'     will inlcude area code, total and seperated across primary and secondary
    #'     schools. 
    #' 
    #' Example:
    #'   - prepped_ehe_data <- prep_ehe_data_download(ehe_data_download)

    ehe_data_filtered <- ehe_data |>
        slice_max(time_period) |>
        mutate(
            code_urn = case_when(
            geographic_level == "Local authority" ~ new_la_code,
            geographic_level == "Regional" ~ region_code,
            geographic_level == "National" ~ country_code
            ),
            code_urn = combine_yorkshire_NE_regions(code_urn),
            number = case_when(
                number == "low" ~ 0,
                grepl("^[0-9.]+$", number) ~ as.numeric(number),
                TRUE ~ NA_real_
            ),
            rate = round_half_up(
                case_when(
                    rate == "low" ~ 0,
                    grepl("^[0-9.]+$", rate) ~ as.numeric(rate),
                    TRUE ~ NA_real_
                ), 2)
        ) |>
        filter(
            !(code_urn %in% c("E13000001","E13000002"))
        )

    # Summarise total data
    ehe_data_total <- ehe_data_filtered |>
        filter(
            filter_group == "Total"
        ) |>
        select(
            time_period,
            time_identifier,
            code_urn,
            total_ehe_number = number,
            rate
        ) |>
        group_by(time_period, time_identifier, code_urn) |>
        summarise(
            total_ehe_number = sum(total_ehe_number, na.rm = FALSE),
            rate = mean(rate, na.rm = FALSE)
        )
    
    # Summarise year group data
    ehe_data_year_group <- ehe_data_filtered |>
        filter(
            filter_group == "Year group"
        ) |>
        mutate(
            phase = case_when(
            str_starts(filter, "(?:Reception|Year (?:[1-6]))\\b")  ~ "primary",
            str_starts(filter, "Year (?:7|8|9|10|11)\\b")  ~ "secondary",
            TRUE ~ NA_character_,
            )
        ) |>
        select(
            time_period,
            time_identifier,
            code_urn,
            filter, 
            number,
            phase
        ) |>
        filter(
            str_starts(filter, "Reception|Year")
        ) |>
        group_by(time_period, time_identifier, code_urn, phase) |>
        summarise(
            total_ehe_number = sum(number)
        )

    # Bring in ONS Population Data for percentage calculations
    ehe_data_year_group <- get_population_data() |>
        select(
            code_urn = area_code,
            primary = primary_population,
            secondary = secondary_population
        ) |>
        pivot_longer(
            cols = c("primary", "secondary"),
            names_to = c("phase"),
            values_to = "number"
        ) |>
        inner_join(
            ehe_data_year_group, population, by=c('phase','code_urn')
        ) |>
        mutate(
            rate = round_half_up((total_ehe_number / number) * 100,2)
        ) |>
        select(
            time_period,
            time_identifier,
            code_urn,
            phase,
            total_ehe_number,
            rate
        )

    ehe_data_final <- rbind(ehe_data_total, ehe_data_year_group) |>
        mutate(
            phase = ifelse(is.na(phase), "total", phase)
        ) |>
        group_by(code_urn) |>
        select(
            code_urn,
            phase,
            ehe = total_ehe_number,
            rate
        ) |>
        pivot_wider(
            names_from = "phase",
            values_from = c("ehe", "rate")
        ) |>
        mutate(
            across(c(starts_with("ehe"), starts_with("rate")),
                \(x) as.numeric(ifelse(!grepl("^[0-9.]+$", x,), -999, x)))
        )

    # Manually add missing London rows
    missing_areas <- tibble(
        code_urn = "E12000007"
        )

    # Add the columns needed and set to -999
    missing_areas <- missing_areas |>
        mutate(
            ehe_total = -999,
            ehe_primary = -999,
            ehe_secondary = -999,
            rate_total = -999,
            rate_primary = -999,
            rate_secondary = -999
        )
    
    # Combine new rows
    ehe_data_final <- bind_rows(ehe_data_final, missing_areas)

    if(nrow(ehe_data_final) != (N_COUNT)) stop("Number of URNs wrong, check data")
    if(any(is.na(ehe_data_final))) stop("NA Present in data, check data")

    return(ehe_data_final)
}


combine_yorkshire_NE_regions <- function(code_urn) {
    #' Takes a vector of URN's and converts the URN for Yorkshire and the Humber (E12000003)
    #' and the North East (E12000001) to equivalent codes (E12000099) to keep in line with 
    #' Ofsted regional grouping
    #' 
    #' Args:
    #'   - code_urn: A vector of URNs to be searched
    #' 
    #' Return:
    #'   - A vector which has converted any URNs matching E12000003 and E12000001
    #'     to E12000099
    #' 
    #' Example:
    #'   - Let `regions` be a vector of all URN codes for each region in the UK.
    #'     combine_yorkshire_NE_regions(regions), would return a vector of URNs
    #'     with "E12000003" and "E12000001" swapped for "E12000099".

    case_when(
        code_urn %in% c("E12000003", "E12000001") ~ "E12000099",
        TRUE ~ code_urn
    )
}


make_breakdown <- function(fsm_status, first_language, sen_provision) {
#' Takes FSM status, first language, and SEN provision vectors and assigns a
#' breakdown category based on predefined pupil characteristics
#'
#' Args:
#'   - fsm_status: A character vector indicating FSM status
#'     (e.g. "FSM eligible", "Total").
#'   - first_language: A character vector indicating pupils' first language
#'     (e.g. "Known or believed to be other than English", "Total").
#'   - sen_provision: A character vector indicating SEN provision status
#'     (e.g. "SEN support / SEN without an EHC plan",
#'     "Education, health and care plan", "All SEN provision", "Total").
#'
#' Return:
#'   - A character vector containing breakdown labels:
#'     "fsm", "eal", "sen", "ehcp", "all_sen", "total", or NA.
#'
#' Example:
#'   - Let `df` be a la level data frame containing FSM, language, and SEN provision columns.
#'     make_breakdown(df$fsm_status, df$first_language, df$sen_provision)
 
  dplyr::case_when(
    fsm_status == "FSM eligible" ~ "fsm",
    first_language == "Known or believed to be other than English" ~ "eal",
    sen_provision == "SEN support / SEN without an EHC plan" ~ "sen",
    sen_provision == "Education, health and care plan" ~ "ehcp",
    sen_provision == "All SEN provision" ~ "all_sen",
    fsm_status == "Total" &
      first_language == "Total" &
      sen_provision == "Total" ~ "total",
    TRUE ~ NA_character_
  )
}


prep_msoa_geometry <- function(boundary_data, lookup_msoa, lookup_la, 
    geoJSON_path = "./output/outfile.geojson") {
    #' Prepares msoa geometry data for upload to the database.
    #' 
    #' Args:
    #'  - boundary_data: sf object of MSOA boundary data for England
    #'  - lookup_msoa: df containing each MSOA and respective LA
    #'  - lookup_la; df containg each LA and respective ofsted region 
    #'  - geoJSON_path: string of path to save file to
    #' 
    #' Return:
    #'  - boundary df for upload to database
    #' 
    
    filtered_boundary_data <- boundary_data |>
    filter(if_any(ends_with("CD"), ~ grepl("^E", .))) |>
    left_join(select(lookup_msoa, -3, -6, -7)) |>
    left_join(lookup_la, by = c("UTLA23CD" = "CTYUA23CD")) |>
    select(
        MSOA21CD, MSOA21NM,
        LAT, LONG,
        CTYUA23CD = UTLA23CD,
        region, region_code
    ) |>
    # st_set_precision sets the 'rounding' of the coordinates and reduces the
    # amount of numbers (data) sent.
    # '1e4' rounds to 4 decimal places, which equates to about 10 m precision in
    # EPSG 4326.
    st_set_precision(1e4) |>
    st_make_valid()

    # Write the file to GeoJSON with reduced precision
    # You will need to delete any existing files called "outfile.geojson"
    filtered_boundary_data |>
        select(MSOA21CD, MSOA21NM) |>
        write_sf(geoJSON_path, delete_dsn = TRUE)

    # Reduce data table
    csv_table <-
        filtered_boundary_data |>
        select(
            MSOA21CD, MSOA21NM,
            centre_lat = LAT,
            centre_lon = LONG,
            within_region = region,
            within_region_code = region_code,
            within_la_code = CTYUA23CD
        ) |>
        rename_with(
            \(x) {
                case_when(
                    grepl("CD$", x) ~ "region_code",
                    grepl("NM$", x) ~ "name",
                    TRUE ~ x
                )
            }
        ) |>
        st_drop_geometry()

    # Read in GeoJSON lines and join to table
    myjson <- readLines(geoJSON_path)

    # The range in the GeoJSON starts at the first 'feature' and continues until the last 'feature'.
    json_range <- nrow(csv_table) + 5
    csv_table$geometry <- gsub(",$", "", myjson[6:json_range])
    
    if(nrow(csv_table) != MSOA_COUNT) stop("some MSOA's missing")
    if(any(is.na(csv_table))) stop("NAs present in data")
    return(csv_table)
}
