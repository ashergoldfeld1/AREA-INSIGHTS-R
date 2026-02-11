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
release_date <- '30/01/2026'
release_number <- '1.5.4'

# Define changes
features <- c(

)

improvements <- c(

)

bug_fixes <- c(
    "Fix for search returning incorrect provider type when EY providers and schools share the same URN"
)


add_announcement(release_date, release_number, features, improvements, bug_fixes)