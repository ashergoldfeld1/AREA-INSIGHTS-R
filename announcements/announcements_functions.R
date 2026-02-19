#' Script of functions for managing announcements and changelog
#' 
#' TOC:
#' * generate_content
#' * add_announcement
#' * update_changelog

# Load functions and constants
source("./helpers/constants.r")
library(glue)
library(DBI)
library(dplyr)
library(dbplyr)
library(htmltools)


generate_content <- function(content_snippet, content_type) {
    #' Generate announcement content 
    #' 
    #' Parameters:
    #' - content_snippet: Character vector of changes.
    #' - content_type: Type of content (e.g., "Features", "Improvements", "Bug fixes").
    #' 
    #' Returns:
    #' - HTML formatted content section (or empty string if no content).
    #' 
    collapse <- paste0(htmlEscape(content_snippet), collapse = "</li><li>")

    if (length(content_snippet) > 0) {
    content <- glue(
    '<h3 class=govuk-heading-m>{content_type}:</h3>
        <ul class="govuk-list govuk-list--bullet">
          <li>{collapse}</li>
        </ul>
    ')
    } else {
        content <- ''
    }
    return(content)
}


add_announcement <- function(release_date, release_number, features, improvements, bug_fixes, data_updates) {
    #' Add a new announcement to the announcements table in the Area Insights staging database.
    #' If successful, also updates the changelog markdown file.
    #' 
    #' Parameters:
    #' - release_date: Date of the release in 'dd/mm/yyyy' format.
    #' - release_number: Release version number in 'X.Y.Z' format.
    #' - features: Character vector of new features.
    #' - improvements: Character vector of improvements.
    #' - bug_fixes: Character vector of bug fixes.
    #' - data_updates: Character vector of data updates since last release.
    #' 
    #' Returns:
    #' - Displays success message if announcement added successfully.
    #' - Stops with error message if insertion fails or validation errors occur.

    # Validate inputs
    if (release_date == '' | release_number == '') {
        stop("Please provide both release_date and release_number.")
    }
    if (length(features) == 0 & length(improvements) == 0 & length(bug_fixes) == 0 & length(data_updates) == 0) {
        stop("Please provide at least one change")
    }
    # Validate date format
    parsed_date <- as.Date(release_date, format = "%d/%m/%Y")
    if (is.na(parsed_date) || release_date != format(parsed_date, "%d/%m/%Y")) {
        stop("Please provide release_date in 'dd/mm/yyyy' format.")
    }
    if (!grepl("^\\d+\\.\\d+\\.\\d+$", release_number)) {
    stop("release_number must be in format X.Y.Z (e.g., '1.5.3')")
    }

    # Generate content sections
    features_content <- generate_content(features, "Features")
    improvements_content <- generate_content(improvements, "Improvements")
    bug_fixes_content <- generate_content(bug_fixes, "Bug fixes")
    data_updates_content <- generate_content(data_updates, "Data updates since last release")

    # Combine all content sections
    content <- glue('{features_content}
            {improvements_content}
            {bug_fixes_content}
            {data_updates_content}
            ')

    # Connect to Area Insights staging database and read announcements table
    announcements <-
        tbl(
            daisy_area_insights_staging,
            in_schema(sql("dbo"), "_announcements_table")
        ) |>
        collect()

    if (any(announcements$title == glue("Release {release_number}"))) {
        stop(glue("Announcement for release {release_number} already exists in the announcements table."))
    }

    # determine sort order
    if (nrow(announcements) == 0) {
        sort_order <- 1
    } else {
        sort_order <- max(announcements$sort_order) + 1
    }

    # Create new row and add to announcements table
    new_row <- data.frame(
        date_added = as.Date(release_date, format = "%d/%m/%Y"),
        title = glue("Release {release_number}"),
        content = content,
        sort_order = sort_order
    )
 
    # Try to insert the new row
    tryCatch({
        dbExecute(
        daisy_area_insights_staging,
        "INSERT INTO _announcements_table (date_added, title, content, sort_order) 
        VALUES (?, ?, ?, ?)",
        params = list(new_row$date_added, new_row$title, new_row$content, new_row$sort_order)
    )
    message("Announcement added successfully!")
    # If successful, update changelog
    update_changelog(release_date, release_number, features, improvements, bug_fixes, data_updates)
    }, error = function(e) {
        stop("Failed to add announcement: ", e$message, "\nCheck database connection.")
    })
}


update_changelog <- function(release_date, release_number, features, improvements, bug_fixes, data_updates, changelog_path = "./announcements/CHANGELOG.md") {
    #' Update the changelog markdown file with the new release information.
    #' 
    #' Parameters:
    #' - release_date: Date of the release in 'dd/mm/yyyy' format.
    #' - release_number: Release version number in 'X.Y.Z' format.
    #' - features: Character vector of new features.
    #' - improvements: Character vector of improvements.
    #' - bug_fixes: Character vector of bug fixes.
    #' - data_updates: Character vector of data updates.
    #' - changelog_path: Path to the changelog file (default: "./announcements/CHANGELOG.md").
    #' 
    #' Returns:
    #' - Displays success message when changelog is updated.

    # Read existing changelog content
    changelog_content <- readLines(changelog_path, warn = FALSE)

    # Create new changelog entry
    new_entry <- c(
        glue("## Release {release_number} - {release_date}"),
        "",
        "```R",
        glue('release_date <- "{release_date}"'),
        glue('release_number <- "{release_number}"'),
        "```",
        "",
        if (length(features) > 0) c(
            "### Features", 
            '```R',
            paste0('"', head(features, -1), '",'),
            paste0('"', tail(features, 1), '"'),
            '```',
            "") 
            else NULL,
        if (length(improvements) > 0) c(
            "### Improvements", 
            '```R',
            paste0('"', head(improvements, -1), '",'),
            paste0('"', tail(improvements, 1), '"'),
            '```',
            "") 
            else NULL,
        if (length(bug_fixes) > 0) c(
            "### Bug fixes", 
            '```R',
            paste0('"', head(bug_fixes, -1), '",'),
            paste0('"', tail(bug_fixes, 1), '"'),
            '```',
            "") 
            else NULL,
        if (length(data_updates) > 0) c(
            "### Data updates since last release", 
            '```R',
            paste0('"', head(data_updates, -1), '",'),
            paste0('"', tail(data_updates, 1), '"'),
            '```',
            "") 
            else NULL,
        "",
        "---",
        ""
    )

    # Insert new entry after the first line (after the main title)
    updated_changelog <- c(
        changelog_content[1:5],
        "",
        new_entry,
        changelog_content[-(1:5)]
    )

    # Write updated content back to the changelog file
    writeLines(updated_changelog, changelog_path)
    message(glue("Changelog updated successfully for Release {release_number}!"))
}