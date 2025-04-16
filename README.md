# This folder contains several R scripts that help with preparing data

## Contents

* `prepare_idaci_data.R`: preparing IDACI values for MSOAs.
* `prepare_fsm_data.R`: preparing free school meal data for LAs and regions.
* `prepare_la_geometru_data.R` and `prepare_msoa_geometry_data.R`: preparing geographical boundaries for LAs and MSOAs.

## Note on using _renv_

_renv_ tracks the packages used and installs them into the `renv` directory. These are ignored by Git by being included in the file `renv/.gitignore`.

If you switch to a different branch without this .gitignore file, the package files will appear ready to  be staged. At this point, you can delete all these files safely as they can be installed again later.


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

## Introduction

This data can be downloaded from the Department for Education's [Explore education statistics page on Schools, pupils and their characteristics](https://explore-education-statistics.service.gov.uk/find-statistics/school-pupils-and-their-characteristics).

We use the percentage of pupils eligible for free school meals in local authorities, Ofsted regions, and schools.

Ofsted combines the North East and Yorkshire & the Humber into a single region. These values must be calculated. We use the placeholder code E12000099 for this region.

In our calculations, we use the columns suffixed '(used for FSM in Performance Tables)'. These should match the values on Compare School and College Performance. Values are calculated as:

$$
\%\textrm{FSM} = \frac{\textrm{pupils known to be eligible for FSM}}{\textrm{number of pupils}}.
$$

## Data sources

Data should be downloaded from [Explore education statistics](https://explore-education-statistics.service.gov.uk/find-statistics/school-pupils-and-their-characteristics). Download all the data and use the following files:

* `data/spc_pupils_fsm.csv`, and
* `supporting-files/spc_school_level_underlying_data.csv`.

Place these files into the directory `R-data-preparation/data`.

## Running the code

1. Open an R terminal.
2. Set the working directory to be `R-data-preparation`.
3. Load _renv_ with `source(".Rprofile")`. This should install and activate renv. You might need to restart your terminal afterwards.
4. Install the required packages with `renv::restore()`.
5. Download the data and put it into the `data/` directory.
6. In the R script, change the time_period on line 13, if necessary. This is the year of the census.
7. Run through the script, line by line.
8. The script will output a file `fsm_table.csv` that can be used for QA or to upload.


# `prepare_la_geometry_data.R` and `prepare_msoa_geometry_data.R`: Preparing geometries for the Area Insights database

This repository contains code to help prepare geographical geometries for upload to our Area Insights SQL database.

There are two files: one for the local authorities and one for middle-layer super output areas (MSOAs). This is because the two geometries require different joins and code.

## Introduction

Geographical outlines of countries, regions, local authorities and Middle-layer Super Output Areas (MSOA) (generally called geometries) can be downloaded from the [ONS Open Geography Portal](https://geoportal.statistics.gov.uk/). We use the outlines provided as GeoJSON files, but these have some issues:

* The files are long streams of JSON data, whereas we want tabular data.
* The files often contain geometries for all of the UK or Great Britain, while we need only the geometries for England.
* The precision of the geometries is high (15+ digits, roughly equal micrometres), so we can reduce the amount of data sent by reducing this precision without losing any visible or meaningful information.
* There are extra bits of data that we don't need because we use a standardised format for LeafletJS.

The code in this repo prepares these GeoJSON files for our data base by doing the following steps:

1. Read in a GeoJSON file as a simple features object.
2. Remove unneeded metadata and join to lookup tables.
3. Write a reduced precision GeoJSON file, with one geometry on each line.
4. Produce a data table ready for writing.
5. Read in the new GeoJSON as text data and add that to the data table as a new column.
6. Write the data table to a CSV file that can then be imported to the data base.

## Data required

Data files are placed in the `R-data-preparation/data` directory. Current files are located there already. The data files required are:

* [Counties and unitary authorities geographical boundaries](https://geoportal.statistics.gov.uk/datasets/ons::counties-and-unitary-authorities-december-2023-boundaries-uk-bsc-2/about) from the ONS Open Geography Portal. Use the clipped, super-generalised version.
* [MSOA geographical boundaries](https://geoportal.statistics.gov.uk/datasets/ons::middle-layer-super-output-areas-december-2021-boundaries-ew-bsc-v3-2/about) from the ONS Open Geography Portal. Use the clipped, super-generalised version.
* [MSOA to UTLA lookup](https://geoportal.statistics.gov.uk/datasets/ons::msoa-2021-to-upper-tier-local-authorities-2023-best-fit-lookup-in-ew/about) from the ONS Open Geography Portal.
* `CTYUA_to_ofsted_region_lookup_2024.csv` in the `data/` directory. This is a handmade lookup table.

The links above provide the most recent data as of 2024-11-08.

Changes to Census geographies (MSOA, LSOA etc) likely occur every decade with the census.

Changes to local authority and region boundaries are infrequent but irregular.

We work with upper tier local authorities (UTLA), which are the same as the combined counties and unitary authorities boundaries. ONS do not provide all of the boundaries in the UTA file.


## Using the script

1. Open an R terminal.
2. Set the working directory to be `R-data-preparation`.
3. Load _renv_ with `source(".Rprofile")`. This should install and activate renv. You might need to restart your terminal afterwards.
4. Install the required packages with `renv::restore()`.
5. Download the relevant geometries file from the ONS Open Geography Portal into the script directory. We use the following:
   * Local authorities: [https://geoportal.statistics.gov.uk/datasets/1d8e75f9179b4048ab1d7cbf712edc4e_0/explore] Use the BSC set (super-generalised and clipped to the coastline). The link will update when LA boundaries change.
   * MSOAs: [https://geoportal.statistics.gov.uk/datasets/61ff711e89ba4c24ae5dc8a487e422a8_0/] Use the BSC set (super-generalised and clipped to the coastline).
6. Change the file name in line 11 to the relevant file.
7. Change the destination database table in line 70.
8. Run through the script. This will output a file called `boundaries.csv`. (The file `outfile.geojson` is a temporary file and can be removed.)

Two temporary files, `boundaries.csv` and `outfile.geojson`, both of these are ignored by Git in the `.gitignore` file.

## Manually uploading the CSV the SQL Server

The R code provides a direct upload option to the area insights database. If needed, the data can also be uploaded manually.

1. Copy the `boundaries.csv` file to your Documents directory. This is not OneDrive, but the Documents folder is synced to *term3hq*.
2. Open SQL Server Management Studio 18 and connect to *daisql1hq*.
3. Expand Databases, then right click on *area_insights* > Tasks > Import Data…. This will bring up the SQL Server Import and Export Wizard.
4. In the Wizard, click Next. Select 'Flat File Source' for the data source. Then find the file using Browse beside File name.
5. Set the Code page to '1252 (ANSI - Latin I)' and the Text qualifier to `"`. Under Advanced, set the `id` and `oustanding` columns to an big integer DataType. Change `geometry` to a text stream DataType. Then click Next.
6. Set the Destination to 'Microsoft OLE DB Provider for SQL Server' and check the Server name and Database are correct. Click Next.
7. Double click under the Destination column to change the table to add the data to, e.g. `[dbo].[_localauthority] or `[dbo].[_msoa]`.
8. Click 'Edit Mappings' and make the Source and Destination columns are correctly mapped. You can also select 'Delete rows in destination table'. Click Next.
9. The next page will warn you of any incompatibilities or changes that might need to be made. Review these then click Next.
10. Make sure 'Run immediately' is checked and click Next.
11. Check through the actions to be performed then click 'Finish'. This will run the import and give you any errors or messages. Check the table has the correct data.

# `prepapre_health-index_scores.R`: health index for country, region and local authorities

## Introduction

We use the 2021 Health Index statistics produced for national, regional and local authority (upper and lower tiers), which can be downloaded from the [ONS](https://www.ons.gov.uk/peoplepopulationandcommunity/healthandsocialcare/healthandwellbeing/datasets/healthindexscoresengland).

This data has the Health Index score in 2021 and was last updated in 2023. We will revisit this if there are not going to be any further updates of this data.

## Data required

Download the data required from the [ONS website](https://www.ons.gov.uk/peoplepopulationandcommunity/healthandsocialcare/healthandwellbeing/datasets/healthindexscoresengland).

Then place the XLSX file in the `data/` directory.

## Using the script

1. Open an R terminal in the `AREA-INSIGHTS-R` directory. This should install and activate _renv_. You may need to restart your terminal and follow the instructions there.
2. If it's your first time, install the required packages with `renv::restore()`.
3. Download the relevant health index data file and place into the `data` directory (see above).
4. Run the script. This will output a file `output/health_index.csv`.

By default, the script will upload and insert the data into a staging table `[daisql1hq].[area_insights].[dbo].[_health_index]`. Alternatively, the output CSV can be uploaded or used for quality assurance.
