# This folder contains several R scripts that help with preparing data

## Contents

* `prepare_idaci_data.R`: preparing IDACI values for MSOAs.
* `prepare_fsm_data.R`: preparing free school meal data for LAs and regions.
* `prepare_la_geometru_data.R` and `prepare_msoa_geometry_data.R`: preparing geographical boundaries for LAs and MSOAs.
* `prepare_population_data.R`: young persons (<= 18) and total populations for MSOAs, LAs, regions, and nationally.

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
    - Start a Data downloads query and download data from Census 2021 data set TS007B - Age by broad age bands. Include the ages 0 to 15 populations for 2021 LSOAs and MSOAs. Include area codes in the Format/Layout section
    - Name this file `population.csv`.

Place these data files into the `R-data-preparation/data` directory. You may need to create this.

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

# `prepare_health-index_scores.R`: health index for country, region and local authorities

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

# `prepare_population_data.R`: preparing population data for multiple geographies.

This file manipulates data from Census 2021 to produce counts of people aged 18 and below in each of MSOAs, UTLAs, government regions, and nationally.

## Introduction

We use Census 2021 data, which can be downloaded from [NOMIS](https://www.nomisweb.co.uk/sources/census_2021). This data is the most accurate count of the UK population, but is infrequently updated. It has benefits over the Annual Population Survey (APS) and Population Estimates (PE):

* Census 2021 population estimates are produced for smaller geographies (down to output area). APS and PE are both available at local authority and above.
* Census 2021 counts the whole population. APS only provides estimates for people aged 16 and above (i.e. 'working age') and is mostly for labour force estimates.
* Census 2021 counts are based on general survey responses. APS and PE figures are extrapolate from the last census using population models.

We can explore the use of population estimates as a potential alternative for more timely data. This will need suitable guidance.

## Data required

Download the data from NOMIS using the data set [TS007 - Age by single year](https://www.nomisweb.co.uk/datasets/c2021ts007). Going through the query view requires the following steps:

1. Geography: all 2021 super output areas - mid layer; some countries - England; all local authorities: county / unitary (as of April 2023); all regions.
2. Age: select 'Total' and all individual ages from 'Aged under 1 year' to 'Aged 18 years', inclusive.
3. Percent: select only 'value'.
4. Format: save as a CSV file with Age in columns and geography in rows; include area codes.
5. Download the data and place into the `data` directory; rename the file `census-population-data.csv`.

Alternatively use the [NOMIS API](https://www.nomisweb.co.uk/api/v01/dataset/NM_2027_1.data.csv?date=latest&geography=637536588...637536596,637540863,637541007,637536597...637536614,637540768,637536615...637536631,637540769,637540864,637536632...637536653,637541008...637541011,637536654...637536666,637541006,637538323...637538386,637540972,637539688...637539722,637541053...637541055,637535843...637535865,637540848,637541043...637541052,637535866...637535954,637535819...637535842,637540798,637540799,637541042,637536667...637536744,637537855...637537883,637537896...637537916,637540980,637540981,637537838...637537854,637537884...637537895,637537917...637537934,637538008...637538071,637539184...637539194,637540836,637539195...637539243,637540826,637539244...637539254,637540953,637539255...637539286,637540839,637539287...637539332,637535141...637535249,637540856,637540865...637540870,637540933...637540936,637535250...637535281,637540950,637540951,637535282...637535333,637540908...637540914,637535334...637535551,637540883...637540885,637535552...637535573,637540886,637540887,637535574...637535653,637536745...637536774,637540770,637541027,637541028,637536775...637536814,637540771,637540846,637540847,637536815...637536835,637541029,637536836...637536882,637539723...637539728,637540989,637539729...637539738,637540990,637540991,637539739...637539770,637540992,637540993,637539771...637539794,637535654...637535753,637540952,637535754...637535818,637540760,637540800,637540801,637540824,637540825,637536295...637536353,637540896...637540899,637536354...637536542,637540809,637540817,637540830,637540831,637536543...637536587,637536883...637536944,637540772,637540774,637540776,637540807,637540808,637540915,637540916,637536945...637536982,637540791,637540858,637540859,637541030,637539601...637539606,637539617...637539636,637539678...637539687,637540818,637540819,637541018,637541019,637539607...637539616,637539637...637539677,637541020,637541021,637538072...637538086,637540784,637538087...637538117,637540979,637538118...637538131,637540785,637538132...637538141,637540827,637538142...637538153,637540761,637538154...637538163,637540872,637540873,637539333...637539343,637540777,637539344...637539374,637540773,637539375...637539411,637540775,637540917,637540918,637539412...637539417,637540820,637540821,637539418...637539457,637540822,637540823,637539458...637539495,637539795...637539823,637540857,637539824...637539836,637540860,637539837...637539850,637540792,637539851...637539891,637536983...637537027,637540998,637540999,637537028...637537059,637540925,637539976...637540014,637540086...637540153,637540932,637540154...637540192,637540430...637540452,637540763,637540453...637540463,637540996,637540997,637540464...637540493,637540654...637540738,637535955...637536075,637540764,637540766,637540850...637540855,637540986...637540988,637536076...637536116,637540762,637536117...637536195,637540767,637540894,637540895,637536196...637536223,637540765,637536224...637536294,637540849,637537300...637537319,637540832,637540833,637537320...637537339,637540888,637540889,637537340...637537372,637540816,637540878,637540954,637540955,637537668...637537686,637540960,637540961,637537651...637537667,637537687...637537702,637537768...637537779,637541034,637541035,637537780...637537788,637540782,637537789...637537837,637540828,637540829,637541033,637538454...637538534,637540928,637540929,637538535...637538552,637540875,637541004,637541005,637538553...637538597,637540930,637540931,637538598...637538624,637538861...637538895,637538913...637538939,637541036,637541037,637538970...637538993,637539496...637539575,637540982,637540983,637539576...637539586,637540861,637540862,637541000,637541001,637539587...637539600,637541002,637541003,637540193...637540203,637540210...637540237,637538940...637538958,637541038,637538994...637539008,637541040,637538896...637538912,637541041,637538959...637538969,637541039,637540252...637540281,637540204...637540209,637540238...637540251,637540783,637534209...637534230,637540756,637534231...637534270,637540904,637540905,637534271...637534297,637540743,637534298...637534330,637540906,637540907,637534331...637534366,637540740,637540745,637540747,637534367...637534392,637541063,637534393...637534434,637540746,637540937,637540938,637534435...637534470,637540749,637540919...637540922,637534471...637534505,637540751,637534506...637534531,637540744,637540879...637540882,637540941...637540944,637534532...637534555,637540871,637540874,637541056...637541059,637534556...637534615,637540752,637534616...637534643,637540753,637540837,637534644...637534704,637540754,637534705...637534730,637540750,637540923,637540924,637534731...637534828,637540758,637534829...637534860,637540741,637540742,637540755,637540958,637540959,637534861...637534920,637540945...637540949,637534921...637534946,637540757,637540876,637540877,637540967...637540970,637534947...637535000,637540759,637540892,637540893,637535001...637535023,637540793,637535024...637535052,637540810,637540811,637541060...637541062,637535053...637535116,637541031,637541032,637535117...637535140,637537373...637537464,637540890,637540891,637537465...637537477,637541016,637541017,637537478...637537545,637540962...637540966,637537546...637537601,637540778,637540926,637540927,637537602...637537632,637541022,637541023,637537633...637537650,637537703...637537767,637540780,637540781,637538387...637538397,637540814,637540815,637538398...637538453,637538699...637538733,637540786,637540795,637538734...637538797,637540779,637540787,637540788,637538798...637538846,637541024...637541026,637538847...637538860,637539009...637539021,637540994,637540995,637539022...637539038,637540812,637540813,637539039...637539111,637540789,637539112...637539123,637540834,637540835,637539124...637539169,637540790,637539170...637539183,637539892...637539927,637540971,637541064,637539928...637539960,637540841,637539961...637539975,637540282...637540307,637540794,637540308...637540401,637540748,637540402...637540417,637540796,637540418...637540429,637540494...637540593,637537060...637537135,637540842...637540845,637540900...637540903,637537136...637537159,637540802,637540803,637537160...637537189,637541012...637541015,637537190...637537220,637540939,637540940,637537221...637537236,637540797,637537276...637537299,637540804...637540806,637537935...637538007,637540739,637540594...637540653,637540973...637540976,637537237...637537275,637538270...637538276,637540838,637540840,637538277...637538322,637540956,637540957,637538164...637538182,637540977,637540978,637538183...637538269,637538625...637538698,637540984,637540985,637540015...637540085,637541065...637541119,637541464,637541120...637541154,637541468...637541470,637541172...637541179,637541465,637541180...637541219,637541463,637541220...637541248,637541472,637541249...637541264,637541462,637541471,637541265...637541298,637541413...637541458,637541466,637541467,637541299...637541329,637541336...637541412,637541155...637541171,637541459,637541461,637541330...637541335,637541460&c2021_age_102=0&measures=20100)

## Using the script

1. Open an R terminal in the `AREA-INSIGHTS-R` directory. This should install and activate _renv_.  You might need to restart your terminal afterwards.
2. If it's your first time, install the required packages with `renv::restore()`.
3. Download the relevant population file from NOMIS into the `data` directory (see above).
4. Modify the numbers of MSOAs, LAs, and regions in lines 8 to 10, if necessary.
5. The `skip` and `n_max` arguments in lines 16 and 17 may also need to be adjusted. Checnge these so that the file head and tail notes aren't read in.
6. Run through the script. This will output a file `output/young_population.csv`.

By default, the script will upload and insert the data to a staging table, `[daisql1hq].[area_insights].[dbo].[_area_populations]`. Alternatively, the output CSV file can be uploaded or used for quality assurance.


# `prepare_la_codes.R`: preparing local authority code lookup

## Introduction

The Department for Education (DfE) uses a different set of codes for local authorities than the Office for National Statistics (ONS) ones that we use. This script produces a lookup table to link those different codes together.

## Data required

Download a CSV file for England by following the links at the bottom of [this page](https://get-information-schools.service.gov.uk/Guidance/LaNameCodes). Put the `Results.zip` file into the `AREA-INSIGHTS-R/data` directory. You do not need to unzip it.

## Using the script

1. Open an R terminal in the `AREA-INSIGHTS-R` directory. This should install and activate _renv_.  You might need to restart your terminal afterwards.
2. If it's your first time, install the required packages with `renv::restore()`.
3. Download the relevant code lookup file into the `data` directory (see above).
4. Run through the script. This will upload the data to the `area_insights_staging` database.


# `prepare_pupil_premium_data.R`: preparing pupil premium data for local authorities

## Introduction

We show the percentage of pupils that have a pupil premium amount of any type. This needs to be calculated as the figures aren't published.


Some local authorities have small values suppressed. These are indicated with the value -999 and can be replaced in the template.

## Data required

Follow [this link](https://www.gov.uk/government/collections/local-authorities-pre-16-schools-funding#pupil-premium) to the relevant pupil premium allocations page. This is updated quarterly.

## Using the script

1. Open an R terminal in the `AREA-INSIGHTS-R` directory. This should install and activate _renv_.  You might need to restart your terminal afterwards.
2. If it's your first time, install the required packages with `renv::restore()`.
3. Download the relevant pupil premium file into the `data` directory (see above).
4. Run through the script. This will upload the data to the `area_insights_staging` database.

# `prepare_population_estimate_data.R`: preparing population data for multiple geographies.

This file manipulates data from Nomis population estimates 2023 based on Census 2021 to produce counts of people aged 18 and below in each of MSOAs, UTLAs, government regions, and nationally.

## Introduction

We use Nomis population estimates 2023 data, which can be downloaded from [NOMIS]https://www.nomisweb.co.uk/datasets/pestsyoala for local authority and [NOMIS]https://www.nomisweb.co.uk/datasets/pestoa2021 for MSOA . This data is the best up-to-date estimate for UK population and its updated every year. 

## Data required

Local authority:
Download the data from NOMIS using the data set [Local authority - Age by single year](https://www.nomisweb.co.uk/datasets/pestsyoala). Going through the query view requires the following steps:

1. Geography: some countries - England; all local authorities: county / unitary (as of April 2023); all regions.
2. Age: select 'All Ages' and all individual ages from 'Aged under 1 year' to 'Aged 18 years', inclusive.
3. Percent: select only 'value'.
4. Format: save as a CSV file with Age in columns and geography in rows; include area codes.
5. Download the data and place into the `data` directory; rename the file `la-population-estimate.csv`

MSOA:
Download the data from NOMIS using the data set [MSOA - Age by single year](https://www.nomisweb.co.uk/datasets/pestoa2021). Going through the query view requires the following steps:

1. Geography: all 2021 super output areas - mid layer.
2. Age: select 'All Ages' and all individual ages from 'Aged under 1 year' to 'Aged 18 years', inclusive.
3. Percent: select only 'value'.
4. Format: save as a CSV file with Age in columns and geography in rows; include area codes.
5. Download the data and place into the `data` directory; rename the file `msoa-population-estimate.csv`

The R code will combine both`la-population-estimate.csv` and `msoa-population-estimate.csv` into one population data


# `prepare_EY_obesity_data.R`: preparing obesity data for reception aged pupils

## Introduction

We show the count and prevalence (percentage) of pupils that are either overwight or obese (combined in dataset).

This data can be downloaded from the NHS's [National Child Measurement Programme](https://digital.nhs.uk/data-and-information/publications/statistical/national-child-measurement-programme). 

This publication aggregates City of London and Isles of Scilly into Hackney and Cornwall, respectively. This is avoid disclosive data.

Ofsted combines the North East and Yorkshire & the Humber into a single region. These values must be calculated. We use the placeholder code E12000099 for this region.

Note: The number of measured children does not equal the number of children in the local authority because this is not a survey of all the children in the local authority. The prevalence is based only on those who were measured and should be treated as an estimate. It should be interpreted with caution.


## Data sources

Download the data from [National Child Measurement Programme , England](https://digital.nhs.uk/data-and-information/publications/statistical/national-child-measurement-programme/2023-24-school-year). Place the file into the `data` directory.

## Running the code

1. Open an R terminal in the `AREA-INSIGHTS-R` directory. This should install and activate _renv_. You might need to restart your terminal afterwards.
2. Install the required packages with `renv::restore()`.
3. Download the data and put it into the `data/` directory.
4. In the R script, update the data path on line 18. Also, because there are headers and footers in the Excel check that the data start and end row indices are correct (do not include the headers). Check the header row indices are correct on line 26 and 27. 
5. Run through the script, line by line.
6. The script will output a file `ey_obesity.csv` that can be used for QA or to upload.

The script will also upload and insert the data into the database table `[area_insights_staging].[dbo].[_ey_obesity]`.