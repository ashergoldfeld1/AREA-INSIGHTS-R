library(dplyr)
library(odbc)
library(dbplyr)
library(tidyr)
library(readr)
library(stringr)
library(purrr)

daisy_census <- dbConnect(
    odbc::odbc(),
    "daisy",
    database = "ZZZ_BI_2024_census",
    driver = "ODBC Driver 17 for SQL Server"
)

# 1 load database data
la_census <- tbl(
    daisy_census,
    in_schema(sql("dbo"), "ZZZPPBDEVAREAINSIGHTS_CENSUS_002")
) |>
    collect()

school_census <- tbl(
    daisy_census,
    in_schema(sql("dbo"), "ZZZPPBDEVAREAINSIGHTS_CENSUS_001")
) |>
    collect()

# 2 load FSM data
area_fsm6 <-
    read_csv(unz("./data/school-pupils-and-their-characteristics_2023-24.zip", "data/spc_fsm6.csv")) |>
    filter(
        time_period == 202324,
        geographic_level == "Local authority",
        phase_type_grouping == "Total",
        breakdown_topic == "Total",
        fsm6_eligibility == "FSM6"
    ) |>
    select(
        la_name, new_la_code,
        fsm6_eligibility, percent_of_pupils, number_of_pupils, denominator
    ) |>
    # pivot_wider(
    #     names_from = fsm6_eligibility,
    #     values_from = percent_of_pupils
    # ) |>
    rename(
        fsm_percent = fsm6_eligibility
        # non_fsm_percent = `Not FSM6`
    )

area_fsm <-
    read_csv(unz("./data/school-pupils-and-their-characteristics_2023-24.zip", "data/spc_pupils_fsm.csv")) |>
    filter(
        time_period == 202324,
        geographic_level == "Local authority",
        phase_type_grouping == "Total"
    ) |>
    select(
        la_name, new_la_code,
        fsm, percent_of_pupils, headcount
    )

fsm_join <-
    full_join(
        la_census,
        area_fsm |>
            filter(
                fsm %in% c(
                    "known to be eligible for free school meals (used for FSM in Performance Tables)",
                    "number of pupils (used for FSM in Performance Tables)"
                )
            ) |>
            pivot_wider(
                names_from = "fsm",
                values_from = c("percent_of_pupils", "headcount")
            ),
        by = c("LA_9CODE" = "new_la_code")
    ) |>
    select(
        LA_9CODE,
        Age5to15orFullTimePreCompulsory,
        FSMELIG,
        `%FSMelig`,
        starts_with("percent_of_pupils"),
        starts_with("headcount")
    )

total_headcount_diff <-
    fsm_join |>
        select(
            LA_9CODE,
            db_headcount = Age5to15orFullTimePreCompulsory,
            dfe_headcount = `headcount_number of pupils (used for FSM in Performance Tables)`
        ) |>
        mutate(
            difference = db_headcount - dfe_headcount
        )
write_csv(
    total_headcount_diff,
    "output/total_headcount_diff.csv"
)

fsm_headcount_diff <-
    fsm_join |>
        select(
            LA_9CODE,
            db_headcount = FSMELIG,
            dfe_headcount = `headcount_known to be eligible for free school meals (used for FSM in Performance Tables)`
        ) |>
        mutate(
            difference = db_headcount - dfe_headcount
        )
write_csv(
    fsm_headcount_diff,
    "output/fsm_headcount_diff.csv"
)


# school-level checks

total_headcount_diff |>
    slice_max(difference, n = 10)

school_census |>
    filter(LA_9CODE == "E06000017") |>
    map_if(is.numeric, \(.x) sum(.x, na.rm = TRUE))

total_headcount_diff |>
    filter(LA_9CODE == "E06000017")


dfe_school_data <-
    read_csv(
        unz("./data/school-pupils-and-their-characteristics_2023-24.zip", "supporting-files/spc_school_level_underlying_data.csv")
    ) |>
    select(
        urn, new_la_code, la_name, `full-time pupils`, `headcount of pupils`
    )

school_comparison <-
    full_join(
        school_census,
        dfe_school_data,
        by = c("URN" = "urn", "LA_9CODE" = "new_la_code")
    ) |>
        select(LA_9CODE, URN, ONROLL, Age5to15orFullTimePreCompulsory, `headcount of pupils`) |>
        mutate(difference = ONROLL - `headcount of pupils`)

school_comparison |>
    filter(difference != 0) |>
    arrange(difference)



# pupil data
pupil_data <- tbl(
    daisy_census,
    in_schema(sql("dbo"), "dsd_Census")
) |>
    filter(
        (AGEATSTARTOFACADEMICYEAR >=5 & AGEATSTARTOFACADEMICYEAR <=15) |
            (AGEATSTARTOFACADEMICYEAR < 5 & PARTTIME == 0),
    ) |>
    collect()

pupil_data_stg <- tbl(
    daisy_census,
    in_schema(sql("dbo"), "stg_dsd_Census")
) |>
    filter(
        (AGEATSTARTOFACADEMICYEAR >=5 & AGEATSTARTOFACADEMICYEAR <=15) |
            (AGEATSTARTOFACADEMICYEAR < 5 & PARTTIME == 0),
    ) |>
    group_by(LA_9CODE) |>
    count() |>
    collect()

nrow(pupil_data)
nrow(pupil_data_stg)

as.list(pupil_data_stg[!pupil_data_stg$PUPILMATCHINGREFANONYMOUS %in% pupil_data$PUPILMATCHINGREFANONYMOUS,])


pupil_data |>
    group_by(AGEATSTARTOFACADEMICYEAR) |>
    count()


pupil_data |>
    filter(
        URN %in% c(142544, 139858),
    ) |>
    group_by(PUPILMATCHINGREFANONYMOUS) |>
    count()


# Age5-15: db 5695      dfe 5697
# ONROLL: 5709


full_join(
    total_headcount_diff,
    pupil_data_stg,
    by = "LA_9CODE"
) |>
    mutate(
        stg_diff = n - dfe_headcount
    ) |>
    arrange(stg_diff) |>
    print(n = Inf)




# 147260