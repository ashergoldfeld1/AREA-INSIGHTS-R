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
    eal_download <-
        eal_data_dfe |>
        filter(
            time_period == 202324,
            phase_type_grouping == "Total",
            ethnicity_minor == "Total",
            language %in% c("Known or believed to be other than English", "Total")
        )

    eal_la <-
        eal_download |>
        filter(
            geographic_level %in% c("Local authority"),
            language == "Known or believed to be other than English"
        ) |>
        pivot_wider(
            names_from = language,
            values_from = percent_of_pupils
        ) |>
        select(
            code_urn = new_la_code,
            eal_percent = `Known or believed to be other than English`
        )

    eal_nat <-
        eal_download |>
        filter(
            geographic_level %in% c("National"),
            language == "Known or believed to be other than English"
        ) |>
        pivot_wider(
            names_from = language,
            values_from = percent_of_pupils
        ) |>
        select(
            code_urn = country_code,
            eal_percent = `Known or believed to be other than English`
        )

    eal_reg <-
        eal_download |>
        filter(
            geographic_level == "Regional"
        ) |>
        select(code_urn = region_code, language, headcount) |>
        pivot_wider(
            names_from = "language",
            values_from = "headcount"
        ) |>
        mutate(
            code_urn = case_when(
                code_urn %in% c("E12000003", "E12000001") ~ "E12000099",
                TRUE ~ code_urn
            )
        ) |>
        group_by(code_urn) |>
        summarise(
            eal_percent = round_half_up(sum(`Known or believed to be other than English`) / sum(`Total`) * 100, 5)
        )

    bind_rows(
        eal_la,
        eal_reg,
        eal_nat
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
    fsm_download <-
        fsm_data_dfe |>
        filter(
            time_period == 202324,
            phase_type_grouping == "Total",
            fsm %in% c(
                "known to be eligible for free school meals (used for FSM in Performance Tables)",
                "number of pupils (used for FSM in Performance Tables)"
            )
        )

    fsm_la <-
        fsm_download |>
        filter(
            geographic_level %in% c("Local authority"),
            fsm ==
                "known to be eligible for free school meals (used for FSM in Performance Tables)",
        ) |>
        select(
            code_urn = new_la_code,
            fsm_percent = percent_of_pupils
        )

    fsm_nat <-
        fsm_download |>
        filter(
            geographic_level %in% c("National"),
            fsm ==
                "known to be eligible for free school meals (used for FSM in Performance Tables)",
        ) |>
        select(
            code_urn = country_code,
            fsm_percent = percent_of_pupils
        )

    fsm_reg <-
        fsm_download |>
        filter(
            geographic_level == "Regional"
        ) |>
        select(code_urn = region_code, fsm, headcount) |>
        pivot_wider(
            names_from = "fsm",
            values_from = "headcount"
        ) |>
        mutate(
            code_urn = case_when(
                code_urn %in% c("E12000003", "E12000001") ~ "E12000099",
                TRUE ~ code_urn
            )
        ) |>
        group_by(code_urn) |>
        summarise(
            fsm_percent = round_half_up(sum(`known to be eligible for free school meals (used for FSM in Performance Tables)`) / sum(`number of pupils (used for FSM in Performance Tables)`) * 100, 5)
        )

    bind_rows(
        fsm_la,
        fsm_reg,
        fsm_nat
    )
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
        filter(
            time_period == 202324,
        ) |>
        transmute(
            code_urn = as.character(urn),
            # Some schools have values suppressed or not present. These are included as NA.
            fsm_percent = as.numeric(case_when(
                `% of pupils known to be eligible for free school meals (Performance Tables)` == "z" ~ NA,
                TRUE ~ `% of pupils known to be eligible for free school meals (Performance Tables)`
            ))
        )
}

prep_sen_area_download <- function(sen_data_area_dfe) {
    sen_filtered <-
        filter(
            time_period == 202324,
            phase_type_grouping == "Total",
            type_of_establishment == "Total",
            hospital_school == "Total",
        ) |>
        select(
            code_urn = new_la_code, sen_support_percent, ehc_plan_percent
        )

    sen_regional <- 
    read_csv(
        "./data/sen_phase_type_new.csv",
    ) |>
    filter(
        time_period == 202324,
        geographic_level == 'Regional',
        phase_type_grouping == "Total",
        type_of_establishment == "Total",
        hospital_school == "Total",
    ) |>
    select(
        code_urn = region_code, sen_support_percent, ehc_plan_percent
    )

    sen_national <-
    read_csv(
        "./data/sen_phase_type_new.csv",
    ) |>
    filter(
        time_period == 202324,
        geographic_level == 'National',
        phase_type_grouping == "Total",
        type_of_establishment == "Total",
        hospital_school == "Total",
    ) |>
    select(
        code_urn = country_code, sen_support_percent, ehc_plan_percent
    )


    sen_table <- bind_rows(
    sen_la,
    sen_regional,
    sen_national,
    )
}