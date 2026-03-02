#' Data preparation and QA functions for code manipulated on SQL
#' and needed here for the QA process.
#'
#' Contents
#' * prep_schools_context
#' * prep_provider_inspections_outcomes
#' * prep_ilacs_outcomes
#' * prep_jtai_data


# packages
library(dplyr)
library(readr)
library(tidyr)
library(stringr)
library(janitor)
library(DBI)
library(dbplyr)


prep_schools_context <- function(schools_context_data, ey_context_data, postcode_db_table, fsm_table, website_table) {
    #' Recreates the stored procedure creating the schools context table
    #'
    #' Args:
    #'   schools_context_data: (data.frame) the data from  `schools_context_data` from schools daily SON
    #'   ey_context_data: (data.frame) the data from  `ey_context_data` from EY external MI
    #'   postcode_db_table: table of postcodes and msoa information
    #'   fsm_table: table with fsm information at provider level
    #'   website_table: table with website information at provider level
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

    website_table <- website_table |>
    collect() |>
    rename_with(tolower) |>
    select(urn, website)

    schools_joined <- schools_context_data |>
        left_join(postcode_db_table, by = "postcode") |>
        left_join(fsm_table, by = c("urn" = "code_urn")) |>
        left_join(website_table, by = "urn") |>
        mutate(
            remit = "Schools"
        ) 

    ey_joined <-
        ey_context_data |>
        left_join(postcode_db_table, by = "postcode") |>
        mutate(
            website = "0",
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
                county,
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
        filter(!is.na(latitude)) |>
        mutate(
            website = coalesce(as.character(website), "0"),
            fsm_percent = coalesce(as.numeric(fsm_percent), -999),
            town = coalesce(
                case_when(!is.na(town) & town != "0" ~ town, TRUE ~ NA_character_),
                parliamentary_constituency
            ),
            provider_name_stripped = remove_special_characters(school_name)
        )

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

    eif_2025_start_date <- as.Date('2025-11-10')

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
        safeguarding_standards = `Safeguarding standards`,
        inclusion = `Inclusion`,
        curriculum_and_teaching = `Curriculum and teaching`,
        achievement = `Achievement`,
        attendance_and_behaviour = `Attendance and behaviour`,
        personal_development_and_wellbeing = `Personal development and well-being`,
        post16_provision = `Post-16 provision`,
        early_years = `Early years`,
        leadership_and_governance = `Leadership and governance`
    ) |>
    collect() |>
    mutate(
        framework = case_when(
                inspection_start_date >= eif_2025_start_date ~ 'EIF_2025',
                inspection_start_date >= '2024-09-01' & inspection_start_date < eif_2025_start_date ~ 'EIF_2024',
                inspection_start_date >= '2019-09-01' & inspection_start_date < '2024-09-01' ~ 'EIF',
                inspection_start_date >= '2015-09-01' & inspection_start_date < '2019-09-01' ~ 'CIF',
                inspection_start_date >= '2012-09-01' & inspection_start_date < '2015-09-01' ~ 'Pre-CIF_1215',
                inspection_start_date < '2012-09-01' ~ 'Pre-CIF_pre12',
                TRUE ~ 'Unknown'),
        count_exceptional = 
            as.integer(str_detect(inclusion, "Exceptional")) + 
            as.integer(str_detect(curriculum_and_teaching, "Exceptional")) +
            as.integer(str_detect(achievement, "Exceptional")) +
            as.integer(str_detect(attendance_and_behaviour, "Exceptional")) +
            as.integer(str_detect(personal_development_and_wellbeing, "Exceptional")) +
            as.integer(str_detect(post16_provision, "Exceptional")) +
            as.integer(str_detect(early_years, "Exceptional")) +
            as.integer(str_detect(leadership_and_governance, "Exceptional")),
        count_strong_standard = 
            as.integer(str_detect(inclusion, "Strong standard")) + 
            as.integer(str_detect(curriculum_and_teaching, "Strong standard")) +
            as.integer(str_detect(achievement, "Strong standard")) +
            as.integer(str_detect(attendance_and_behaviour, "Strong standard")) +
            as.integer(str_detect(personal_development_and_wellbeing, "Strong standard")) +
            as.integer(str_detect(post16_provision, "Strong standard")) +
            as.integer(str_detect(early_years, "Strong standard")) +
            as.integer(str_detect(leadership_and_governance, "Strong standard")),
        count_expected_standard = 
            as.integer(str_detect(inclusion, "Expected standard")) + 
            as.integer(str_detect(curriculum_and_teaching, "Expected standard")) +
            as.integer(str_detect(achievement, "Expected standard")) +
            as.integer(str_detect(attendance_and_behaviour, "Expected standard")) +
            as.integer(str_detect(personal_development_and_wellbeing, "Expected standard")) +
            as.integer(str_detect(post16_provision, "Expected standard")) +
            as.integer(str_detect(early_years, "Expected standard")) +
            as.integer(str_detect(leadership_and_governance, "Expected standard")),
        count_needs_attention = 
            as.integer(str_detect(inclusion, "Needs attention")) + 
            as.integer(str_detect(curriculum_and_teaching, "Needs attention")) +
            as.integer(str_detect(achievement, "Needs attention")) +
            as.integer(str_detect(attendance_and_behaviour, "Needs attention")) +
            as.integer(str_detect(personal_development_and_wellbeing, "Needs attention")) +
            as.integer(str_detect(post16_provision, "Needs attention")) +
            as.integer(str_detect(early_years, "Needs attention")) +
            as.integer(str_detect(leadership_and_governance, "Needs attention")),
        count_urgent_improvement = 
            as.integer(str_detect(inclusion, "Urgent improvement")) + 
            as.integer(str_detect(curriculum_and_teaching, "Urgent improvement")) +
            as.integer(str_detect(achievement, "Urgent improvement")) +
            as.integer(str_detect(attendance_and_behaviour, "Urgent improvement")) +
            as.integer(str_detect(personal_development_and_wellbeing, "Urgent improvement")) +
            as.integer(str_detect(post16_provision, "Urgent improvement")) +
            as.integer(str_detect(early_years, "Urgent improvement")) +
            as.integer(str_detect(leadership_and_governance, "Urgent improvement")),
        count_not_applicable = 
            as.integer(str_detect(inclusion, "Not applicable")) + 
            as.integer(str_detect(curriculum_and_teaching, "Not applicable")) +
            as.integer(str_detect(achievement, "Not applicable")) +
            as.integer(str_detect(attendance_and_behaviour, "Not applicable")) +
            as.integer(str_detect(post16_provision, "Not applicable")) +
            as.integer(str_detect(early_years, "Not applicable")) +
            as.integer(str_detect(leadership_and_governance, "Not applicable")),
        count_no_judgement = 
            as.integer(str_detect(inclusion, "No judgement")) + 
            as.integer(str_detect(curriculum_and_teaching, "No judgement")) +
            as.integer(str_detect(achievement, "No judgement")) +
            as.integer(str_detect(attendance_and_behaviour, "No judgement")) +
            as.integer(str_detect(personal_development_and_wellbeing, "No judgement")) +
            as.integer(str_detect(post16_provision, "No judgement")) +
            as.integer(str_detect(early_years, "No judgement")) +
            as.integer(str_detect(leadership_and_governance, "No judgement")),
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
    # ey_inspections_data <- ey_inspections_data |>
    # filter(MR_Event_type_grouping %in% c(
    #     "Early years register (full Inspection)",
    #     "Early years register (No children on roll)",
    #     "Early years register (Out-of-school day care)",
    #     "Childcare register"
    #     )) |>
    #     collect()

    # Pull out the EY providers
    providers <- providers |>
        filter(remit == "EY") |>
        select(urn) |>
        collect()


    # EY inspections
    ey_inspections_data <- ey_datamart_table |>
    select(urn = URN,
        event_type_grouping = `MR_Event_type_grouping`,
        inspection_type = `MR_Event type`,
        inspection_end_date = `MR_Event End Date`,
        overall_effectiveness = `MR_Overall effectiveness`,
        quality_of_education = `MRFULL_Quality of Education`,    
        personal_development = `MRFULL_Personal development`,
        behaviour_and_attitude = `MRFULL_Behaviour and attitudes`,
        effectiveness_of_leadership_and_management = `MRFULL_Effectiveness of leadership and management`,
        safeguarding_is_effective = `MRFULL_Safeguarding is effective?`,
        safeguarding_standards = `MR_Safeguarding standards met?`,
        inclusion = `MR_Inclusion`,
        curriculum_and_teaching = `MR_Curriculum and teaching`,
        achievement = `MR_Achievement`,
        leadership_and_governance = `MR_Leadership and governance`,
        behaviour_attitudes_and_routines = `MR_Behaviour, attitudes and establishing routines`,
        childrens_welfare_and_wellbeing = `MR_Children's welfare and well-being`,
        count_exceptional =  `MR_Count_Exceptional_ea`,	
		count_strong_standard = `MR_Count_Strong_standard_ea`,			
		count_expected_standard = `MR_Count_Expected_standard_ea`,			
	    count_needs_attention = `MR_Count_Needs_attention_ea`,		
		count_urgent_improvement = `MR_Count_Urgent_improvement_ea`	
    ) |>
    collect() |>
    mutate(
        urn_at_inspection = str_c("EY_", urn),
        ungraded_inspection_urn_at_inspection = str_c("EY_", urn),
        urn = str_c("EY_", urn),
        inspection_start_date = case_when(
            inspection_end_date < eif_2025_start_date & event_type_grouping == 'Early years register (full Inspection)' 
                ~ inspection_end_date,
            inspection_end_date >= eif_2025_start_date & event_type_grouping != 'Childcare register' 
                ~ inspection_end_date,
            TRUE ~ NA
        ),
        date_of_latest_ungraded_inspection = case_when(
            inspection_end_date < eif_2025_start_date & event_type_grouping != 'Early years register (full Inspection)' 
                ~ inspection_end_date,
            inspection_end_date >= eif_2025_start_date & event_type_grouping == 'Childcare register' 
                ~ inspection_end_date,
            TRUE ~ NA
        ),
        ungraded_inspection_overall_outcome = case_when(
            inspection_end_date < eif_2025_start_date & event_type_grouping != 'Early years register (full Inspection)' 
                ~ overall_effectiveness,
            inspection_end_date >= eif_2025_start_date & event_type_grouping == 'Childcare register' 
                ~ overall_effectiveness,
            TRUE ~ NA
        ),
        framework = case_when(
            inspection_end_date >= eif_2025_start_date & event_type_grouping != 'Childcare register' ~ 'EIF_2025',
            TRUE ~ 'EY'
        ),
        inspection_end_date = case_when(
            inspection_end_date < eif_2025_start_date & event_type_grouping == 'Early years register (full Inspection)' 
                ~ inspection_end_date,
            inspection_end_date >= eif_2025_start_date & event_type_grouping != 'Childcare register' 
                ~ inspection_end_date,
            TRUE ~ NA
        ),
        overall_effectiveness = case_when(
            inspection_end_date < eif_2025_start_date & event_type_grouping == 'Early years register (full Inspection)' 
                ~ overall_effectiveness,
            TRUE ~ NA
        )
    )

    # filter to only the relevant inspections for EY providers
    final_ey_df <- providers |>
        left_join(
            ey_inspections_data,
            by = "urn"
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
                ungraded_inspection_urn_at_inspection,
                safeguarding_standards, inclusion,
                curriculum_and_teaching, achievement, attendance_and_behaviour,
                personal_development_and_wellbeing, post16_provision,
                early_years, leadership_and_governance,
                behaviour_attitudes_and_routines, childrens_welfare_and_wellbeing
            ),
            \(x) {
                case_when(
                    is.na(x) ~ "9",
                    x == "-" ~ "9",
                    TRUE ~ as.character(x)
                )
            }
        ),
        across(
            c(
                count_exceptional, count_strong_standard, count_expected_standard,
                count_needs_attention, count_urgent_improvement, count_not_applicable, count_no_judgement
            ),
            \(x) {
                case_when(
                    is.na(x) ~ 0,
                    TRUE ~ as.integer(x)
                )
            }
        )
    )
    
    return(source_tables_joined)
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