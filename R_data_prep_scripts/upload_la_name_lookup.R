#' This code uploads the LA name look up to the Area Insights database and the full list of la names, regions and national with ons codes.
#' The first dataset was taken from a lookup used in the social care D&I team
#' Outputs:
#'   - commonly used la names and their ons codes
#'   - list of la, region, and national names and their ons codes


# 1. Load the required libraries.
library(readr)
library(odbc)
library(dbplyr)


# 2. Read the data.
# Download from the Sharepoint 
# https://ofsted365.sharepoint.com/sites/TM-AreaInsights/Shared%20Documents/Forms/AllItems.aspx?id=%2Fsites%2FTM%2DAreaInsights%2FShared%20Documents%2FGeneral%2FDevelopment%20%28coding%2C%20data%2C%20Figma%29%2FData&viewid=bd8e402d%2Df506%2D4292%2D8b7d%2Daf8942daca14&clickparams=eyAiWC1BcHBOYW1lIiA6ICJNaWNyb3NvZnQgT3V0bG9vayIsICJYLUFwcFZlcnNpb24iIDogIjE2LjAuMTg1MjYuMjAyODYiLCAiT1MiIDogIldpbmRvd3MiIH0%3D

la_ons_codes <-
    read_csv("data/Common LA names and ons codes.csv")


# write the table directly to the database
ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

dbWriteTable(ai_staging_db, "_common_la_names_ons_codes", la_ons_codes, overwrite = TRUE)

# Download from the Sharepoint 
# https://ofsted365.sharepoint.com/:x:/r/sites/TM-AreaInsights/Shared%20Documents/General/Development%20(coding,%20data,%20Figma)/Data/LA%20name%20and%20code%20lookups/la_regions_national_codes.csv?d=w3f254fea54124e84ad7ad5868116b62b&csf=1&web=1&e=PTEV0V

la_region_national_ons_codes <-
    read_csv("data/la_regions_national_codes.csv")


dbWriteTable(ai_staging_db, "_la_region_national_ons_codes", la_region_national_ons_codes, overwrite = TRUE)


