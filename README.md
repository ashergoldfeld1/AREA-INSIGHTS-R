# This folder contains several R scripts that help with preparing data

## Contents

* `prepare_idaci_data.R`: preparing IDACI values for MSOAs.
* `XXX.R`: preparing free school meal data for LAs and regions.

# `prepare_idaci_data.R`: Income Deprivation Affecting Children Index (IDACI) data

## Introduction

The Income Deprivation Affecting Children Index (IDACI) measures how the income subdomain of the Index of Multiple Deprivation (IMD) specifically affects children aged 0 to 15 (under 16) in England. This most recently became available with the [2019 IMD statistics](https://www.gov.uk/government/statistics/english-indices-of-deprivation-2019).

IDACI is a 'rate', meaning that it's the proportion of children in an area that are income deprived. 

These statistics are prepared at LSOA level and are intended to provide a high-resolution picture of deprivation across England. However, for our Area Insights tool, we want to prepare a data set at MSOA level.

## Aggregating the IDACI scores

The research report ([available here](https://www.gov.uk/government/publications/english-indices-of-deprivation-2019-research-report)) describes the three-step process to calculate the statistics for higher geographies:

1. Get the relevant look up tables to convert the 2019 LSOA geography to 2021 LSOA geography.
2. Sum the population-weighted scores from the 2021 LSOA geography to 2021 MSOA geography.
3. Rank the resulting scores across the 2021 MSOAs.

We use the population-weighted scores from step 2 rather than the rank calculated in step 3. Because this is IDACI, we use the population of 0 to 15 year olds to weight the scores.

IDACI was calculated using the Census 2011 LSOA geography, but we are using the Census 2021 geography. We need to convert between the two census geographies first. There are some LSOAs that have been split and some were joined. We apply the population-weighting method to these too.

Population weighting requires multiplying the score by the population of the LSOA then dividing by the aggregated MSOA population:

$$
\begin{align*}
\textrm{weighted LSOA score} &= \textrm{LSOA score} \times \textrm{LSOA population} \\
\textrm{weighted MSOA score} &= \frac{\sum \textrm{weighted LSOA scores}}{\sum \textrm{LSOA populations}}.
\end{align*}
$$

As an example, say there are two LSOAs in our MSOA. One LSOA has a score of 0.25 and a child population of 500, the other has a score of 0.4 and a child population of 1,200. The weighted MSOA score is calculated as:

$$
\begin{align*}
\textrm{LSOA 1} &= 0.25 \times 500 = 125 \\
\textrm{LSOA 2} &= 0.4 \times 1200 = 480 \\
\textrm{MSOA} &= \frac{125 + 480}{500 + 1200} = \frac{605}{1700}\\
     &= \mathbf{0.356}.
\end{align*}
$$

As LSOA 2 has the larger population, it 'pulls' the MSOA score closer to 0.4 than 0.25.

Our full method implemented in R is:

1. Load the IDACI data and filter to only areas in England.
2. Join the IDACI 2011 LSOA data to the LSOA 2011-2021 lookup table.
3. Calculate the population-weighted average IDACI score in the 2021 LSOAs using the 2019 IDACI score and population data.
4. Join the IDACI 2021 data from step 3 to the 2021 LSOA-MSOA lookup table.
5. Join the combined IDACI 2021 + lookup data from step 4 to the Census 2021 LSOA and MSOA populations data.
6. Calculate the population-weighted average IDACI score in the 2021 MSOAs using the 2021 LSOA IDACI scores and Census 2021 population data.
7. Write the MSOA code and IDACI score columns to a CSV file.
8. Write the MSOA code and IDACI score columns to the database table [area_insights].[dbo].[_idaci_msoa_score], overwriting the previous data.

## Data sources

The following data sets are required:

* Indices of Deprivation scores and population denominators: download 'File 7' from the [statistics web page](https://www.gov.uk/government/statistics/english-indices-of-deprivation-2019).
    - This file contains the IDACI scores and under-16 populations for 2011 LSOAs.
* Exact fit lookup for 2011 LSOAs to 2021 LSOAs: download the table from the [ONS Open Geography portal](https://geoportal.statistics.gov.uk/datasets/ons::lsoa-2011-to-lsoa-2021-to-local-authority-district-2022-exact-fit-lookup-for-ew-v3/about).
    - The 'exact fit' lookup gives details on where LSOAs have been split or merged between 2011 and 2021, or where the changes are more complex. This information is useful for out population-weighting.
* Lookup for 2021 LSOAs to 2021 MSOAs: download the table from [ONS Open Geography Portal](https://geoportal.statistics.gov.uk/datasets/ons::output-area-2021-to-lsoa-to-msoa-to-lad-december-2021-exact-fit-lookup-in-ew-v3/about).
    - This data table list from the lower-level output areas.
* Census 2021 population data: download from [NOMIS](https://www.nomisweb.co.uk/).
    - Start a Data downloads query and download data from Census 2021 data set TS007B - Age by broad age bands. Include the ages 0 to 15 populations for 2021 LSOAs and MSOAs.
    - Name this file `population.csv`.

Place these data files into the `R-data-preparation/data` directory. You may need to crete this.

## Running the code

This repo uses _renv_ to manage the package versions. It has been tested on R 4.4.0.

1. Open an R terminal and set the working directory to `R-data-preparation` (`setwd("path/to/R-data-preparation")`).
2. Load _renv_ with `source(".Rprofile")`. This will install _renv_ and you may need to restart the terminal afterwards.
3. Install the required packages with `renv::restore()`.
4. Change the file names in `prepare_idaci_data.R` as required for new data sources.
5. Run the code, line by line, to produce the data.

This script will produce a CSV file that can be used to upload manually and for QA. It can also upload the data directly to the database table `[area_insights].[dbo].[_idaci_msoa_score]`, ready to be used in the stored procedures.

## Error checking and quality assurance

The code has some checks for errors.

Currently, it checks that the intermediate data.frames have the expected number of rows, matching LSOA and MSOA numbers. These must be changed manually.

The code will also produce an error if any of data columns required for calculations have `NA` values as this will create erroneous results downstream.

If these errors occur, they must be resolved in the data.

This code will be QAd for logic and for the initial data run. Additional spot checks, using the methodology defined above, should be carried out ad hoc.

## Changing branches with _renv_

_renv_ installs the packages into a folder in its directly. `renv/.gitignore` ensures these aren't tracked by git.

If you switch to a branch that removes this file, the package and data files appear ready to be staged. You can delete these files safely and reinstall them next time you need to run the R code.


# `prepare_fsm_data.R`: Free School Meals percentages

This is the percentage of pupils eligible for free school meals on the date of the School Census.