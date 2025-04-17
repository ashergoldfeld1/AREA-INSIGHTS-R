library(dplyr)
library(odbc)
library(dbplyr)
library(tidyr)
library(readr)
library(stringr)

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
