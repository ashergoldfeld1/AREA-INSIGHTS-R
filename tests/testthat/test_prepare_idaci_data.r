library(readr)
library(dplyr)
library(testthat)

# 2. Read the data.
iod_scores <- read_csv("./data/File_7_IoD2025_All_Ranks_Scores_Deciles_Population_Denominators.csv")
lsoa_msoa_lookup <- read_csv("./data/Output_Area_to_Lower_layer_Super_Output_Area_to_Middle_layer_Super_Output_Area_to_Local_Authority_District_(December_2021)_Lookup_in_England_and_Wales_v3.csv") 
population <- read_csv("./data/population.csv", skip = 4) 
idaci_la_data <-
  read_excel(
    "./data/File_11_-_IoD2025_Local_Authority_District_Summaries__upper-tier_.xlsx",
    sheet = "IDACI"
  ) 


test_list <- list(
    iod_scores = iod_scores |> select(
        `LSOA code (2021)`,
        `Income Deprivation Affecting Children Index (IDACI) Score (rate)`,
        `Dependent Children aged 0-15: mid 2022`
    ),
    lsoa_msoa_lookup = lsoa_msoa_lookup |> select(
        LSOA21CD,
        MSOA21CD,
        LAD22CD),
    population = population |> select(
        mnemonic,
        `Aged 4 years and under`,
        `Aged 5 to 9 years`,
        `Aged 10 to 15 years`
    ),
    idaci_la_data = idaci_la_data |> select(
        `Upper Tier Local Authority District code (2024)`,
        `IDACI - Average score`
    )
)

saveRDS(test_list, "./tests/testthat/test_list.rds")

# 