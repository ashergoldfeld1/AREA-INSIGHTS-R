#' This code updated the announcements table in the Area Insights staging database.
#' 
#' How to use:
#' 1. Update the `release_date`, `release_number`, `features`, `improvements`, and `bug_fixes` variables as needed.
#'    Each of the `features`, `improvements`, and `bug_fixes` variables should be a character vector containing the respective changes for the release.
#'    If there are no changes in a category, leave the vector empty (e.g., `features <- c()`).
#' 2. Run the script to append a new announcement to the `_announcements_table` in the Area Insights staging database.
#' 3. The announcement will also be added to the `CHANGELOG.md` file in the `announcements` directory.
#' 
#' Commit the changes to the repository after running the script.
#' 
#' See README.md for more details on how to run the script.


source("./announcements/announcements_functions.R")

# Parameters
release_date <- '12/03/2026'
release_number <- '1.7.0'

# Define changes
features <- c(
	"Mobile-optimised popup redesign - popups now appear below the map for improved usability on mobile devices",
	"Postcode search results page displaying all postcodes matching partial search terms",
	"Fuzzy matching on provider search to find providers even with spelling variations or typos"
)

improvements <- c(
    "Added 'clear all' button to quickly reset all selected filters and overlays",
	"Package upgrade to Django 5.2.11",
	"Added school website links to provider information",
	"Updated childcare terminology to explicitly state 'registered childcare'",
	"Search bar now generates specific URLs with provider or postcode details instead of generic map links)",
	"'Search this area' button only shows after the map has been moved"
)

bug_fixes <- c(
)

data_updates <- c(
)

add_announcement(release_date, release_number, features, improvements, bug_fixes, data_updates)