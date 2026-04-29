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
release_date <- '29/04/2026'
release_number <- '1.8.2'

# Define changes
features <- c(
)

improvements <- c(
    "Multiple improvements to help with search engine optimisation",
	"Local authority search results page displaying all that match partial search terms",
	"Package upgrades"
)

bug_fixes <- c(
)

data_updates <- c(
)

add_announcement(release_date, release_number, features, improvements, bug_fixes, data_updates)