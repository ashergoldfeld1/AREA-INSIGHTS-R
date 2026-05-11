library(odbc)

# Constants
LSOA_COUNT <- 33755
MSOA_COUNT <- 6856
LA_COUNT <- 153
REGION_COUNT <- 8
NAT_COUNT <- 1
N_COUNT <- LA_COUNT + REGION_COUNT + NAT_COUNT

# these prevent scientific notation, e.g. 100000 converts to 1e+05 
base::options("scipen" = 10)

# Connections
daisy_area_insights_staging <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")
daisy_area_insights <- dbConnect(odbc::odbc(), "daisy", database = "area_insights")

# set proxies
Sys.setenv(http_proxy = "http://proxy:8080") 
Sys.setenv(https_proxy = "http://proxy:8080")