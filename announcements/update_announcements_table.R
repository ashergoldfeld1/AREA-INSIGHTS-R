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
release_date <- '18/02/2026'
release_number <- '1.6.0'

# Define changes
features <- c(
	"Announcements page to keep users informed of updates and improvements",
	"Popup redesign - snapped to top right corner with default distance changed to 1 mile",
	"Added new data layers to the map view for area insights"
)

improvements <- c(
    "Added feedback survey to Beta banner",
	"Changed colour of provider pin when displayed in my list",
	"Selected provider pin now appears larger than unselected pins on the map",
	"Package upgrades including Django upgraded to 5.2.10",
	"Added search term display to the provider results page", 
	"Included childminders, FES and independent schools in \"why no providers found\" message", 
	"Accessibility improvements to the report card popup",
	"Refined language provider count and data layer descriptions on the map page"
)

bug_fixes <- c(
    "Fixed search bar button alignment on the map page",
	"Updated FSM and IDACI data handling following database field type changes"
)

data_updates <- c(
	"Elective home education publication",
	"Pupil attendance (termly) updated to autumn term 2025 data"
)

add_announcement(release_date, release_number, features, improvements, bug_fixes, data_updates)