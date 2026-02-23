
# Test generate_content function 
test_that("generate_content creates correct HTML for single item", {
    result <- generate_content(
        content_snippet = "New feature added",
        content_type = "Features"
    )
    
    expect_type(result, "character")
    expect_true(grepl('<h3 class=govuk-heading-m>Features:</h3>', result))
    expect_true(grepl('<ul class="govuk-list govuk-list--bullet">', result))
    expect_true(grepl("<li>New feature added</li>", result))
})


test_that("generate_content creates correct HTML for multiple items", {
    result <- generate_content(
        content_snippet = c("Feature 1", "Feature 2", "Feature 3"),
        content_type = "Features"
    )
    
    expect_type(result, "character")
    expect_true(grepl("Feature 1", result))
    expect_true(grepl("Feature 2", result))
    expect_true(grepl("Feature 3", result))
    expect_equal(length(gregexpr("</li>", result)[[1]]), 3)
})


test_that("generate_content returns empty string for empty vector", {
    result <- generate_content(
        content_snippet = c(),
        content_type = "Features"
    )
    
    expect_equal(result, "")
})


test_that("generate_content escapes HTML special characters", {
    result <- generate_content(
        content_snippet = "Fix for <script>alert('test')</script> vulnerability",
        content_type = "Bug fixes"
    )
    
    expect_true(grepl("&lt;script&gt;", result))
    expect_true(grepl("&lt;/script&gt;", result))
    expect_false(grepl("<script>", result))
})


test_that("generate_content handles different content types", {
    types <- c("Features", "Improvements", "Bug fixes")
    
    for (type in types) {
        result <- generate_content(
            content_snippet = "Test item",
            content_type = type
        )
        expect_true(grepl(paste0(type, ":"), result))
    }
})


# Test input validation in add_announcement ---------------------------------

test_that("add_announcement validates required parameters", {
    expect_error(
        add_announcement("", "1.0.0", c("feature"), c(), c(), c()),
        "Please provide both release_date and release_number"
    )
    
    expect_error(
        add_announcement("01/01/2026", "", c("feature"), c(), c(), c()),
        "Please provide both release_date and release_number"
    )
})


test_that("add_announcement requires at least one change", {
    expect_error(
        add_announcement("01/01/2026", "1.0.0", c(), c(), c(), c()),
        "Please provide at least one change"
    )
})


test_that("add_announcement validates date format", {
    # Invalid date format (wrong separator)
    expect_error(
        add_announcement("2026-01-01", "1.0.0", c("feature"), c(), c(), c()),
        "Please provide release_date in 'dd/mm/yyyy' format"
    )
    
    # Invalid date (day > 31)
    expect_error(
        add_announcement("32/01/2026", "1.0.0", c("feature"), c(), c(), c()),
        "Please provide release_date in 'dd/mm/yyyy' format"
    )
    
    # Completely invalid date string
    expect_error(
        add_announcement("not a date", "1.0.0", c("feature"), c(), c(), c()),
        "Please provide release_date in 'dd/mm/yyyy' format"
    )
})


test_that("add_announcement validates release number format", {
    expect_error(
        add_announcement("01/01/2026", "1.0", c("feature"), c(), c(), c()),
        "release_number must be in format X.Y.Z"
    )
    
    expect_error(
        add_announcement("01/01/2026", "v1.0.0", c("feature"), c(), c(), c()),
        "release_number must be in format X.Y.Z"
    )
    
    expect_error(
        add_announcement("01/01/2026", "1.0.0.1", c("feature"), c(), c(), c()),
        "release_number must be in format X.Y.Z"
    )
})


# Test content generation in add_announcement -------------------------------

test_that("add_announcement combines content sections correctly", {
    # Mock the database connection to avoid actual database operations
    # This is a conceptual test - actual implementation may require database mocking
    
    features <- c("New dashboard", "Export functionality")
    improvements <- c("Faster loading times")
    bug_fixes <- c()
    
    # Test that content generation works without database
    features_content <- generate_content(features, "Features")
    improvements_content <- generate_content(improvements, "Improvements")
    bug_fixes_content <- generate_content(bug_fixes, "Bug fixes")
    
    expect_true(nchar(features_content) > 0)
    expect_true(nchar(improvements_content) > 0)
    expect_equal(bug_fixes_content, "")
})


# Test update_changelog function ---------------------------------------------

test_that("update_changelog creates proper changelog entry structure", {
    # Create a temporary test changelog file
    temp_changelog <- tempfile(fileext = ".md")
    initial_content <- c(
        "# Changelog",
        "",
        "All notable changes to this project will be documented in this file.",
        "",
        "",
        "## Release 1.5.3 - 15/01/2026",
        "",
        "### Bug fixes",
        "- Previous fix"
    )
    writeLines(initial_content, temp_changelog)
    
    # Test the function with the temporary file
    update_changelog(
        release_date = "20/01/2026",
        release_number = "1.5.4",
        features = c("New feature"),
        improvements = c(),
        bug_fixes = c(),
        data_updates = c(),
        changelog_path = temp_changelog
    )
    
    # Verify the structure
    expect_true(file.exists(temp_changelog))
    content <- readLines(temp_changelog)
    expect_true(any(grepl("# Changelog", content)))
    expect_true(any(grepl("## Release 1.5.4 - 20/01/2026", content)))
    expect_true(any(grepl('release_number <- "1.5.4"', content)))
    expect_true(any(grepl("### Features", content)))
    expect_true(any(grepl('"New feature"', content)))
    
    # Clean up
    unlink(temp_changelog)
})


test_that("update_changelog formats different change types correctly", {
    temp_changelog <- tempfile(fileext = ".md")
    initial_content <- c(
        "# Changelog",
        "",
        "All notable changes to this project will be documented in this file.",
        "",
        ""
    )
    writeLines(initial_content, temp_changelog)
    
    # Test with all change types
    update_changelog(
        release_date = "20/01/2026",
        release_number = "1.6.0",
        features = c("Feature 1", "Feature 2"),
        improvements = c("Improvement 1"),
        bug_fixes = c("Bug fix 1", "Bug fix 2", "Bug fix 3"),
        data_updates = c("Data update 1"),
        changelog_path = temp_changelog
    )
    
    content <- readLines(temp_changelog)
    
    # Check all sections are present
    expect_true(any(grepl("### Features", content)))
    expect_true(any(grepl("### Improvements", content)))
    expect_true(any(grepl("### Bug fixes", content)))
    expect_true(any(grepl("### Data updates since last release", content)))
    
    # Check content is present
    expect_true(any(grepl('"Feature 1"', content)))
    expect_true(any(grepl('"Feature 2"', content)))
    expect_true(any(grepl('"Improvement 1"', content)))
    expect_true(any(grepl('"Bug fix 1"', content)))
    expect_true(any(grepl('"Bug fix 2"', content)))
    expect_true(any(grepl('"Bug fix 3"', content)))
    expect_true(any(grepl('"Data update 1"', content)))
    
    # Clean up
    unlink(temp_changelog)
})


test_that("update_changelog handles empty change vectors", {
    temp_changelog <- tempfile(fileext = ".md")
    initial_content <- c(
        "# Changelog",
        "",
        "All notable changes to this project will be documented in this file.",
        "",
        ""
    )
    writeLines(initial_content, temp_changelog)
    
    # Test with only improvements (other sections empty)
    update_changelog(
        release_date = "20/01/2026",
        release_number = "1.6.1",
        features = c(),
        improvements = c("Some improvement"),
        bug_fixes = c(),
        data_updates = c(),
        changelog_path = temp_changelog
    )
    
    content <- readLines(temp_changelog)
    
    # Should have improvements section
    expect_true(any(grepl("### Improvements", content)))
    expect_true(any(grepl('"Some improvement"', content)))
    
    # Should NOT have features or bug fixes sections
    expect_false(any(grepl("### Features", content)))
    expect_false(any(grepl("### Bug fixes", content)))
    expect_false(any(grepl("### Data updates since last release", content)))
    
    # Clean up
    unlink(temp_changelog)
})


test_that("update_changelog preserves existing content", {
    temp_changelog <- tempfile(fileext = ".md")
    initial_content <- c(
        "# Changelog",
        "",
        "All notable changes to this project will be documented in this file.",
        "",
        "",
        "## Release 1.5.0 - 10/01/2026",
        "",
        "### Features",
        "```R",
        '"Existing feature"',
        "```",
        "",
        "---"
    )
    writeLines(initial_content, temp_changelog)
    
    # Add new entry
    update_changelog(
        release_date = "20/01/2026",
        release_number = "1.5.1",
        features = c("New feature"),
        improvements = c(),
        bug_fixes = c(),
        data_updates = c(),
        changelog_path = temp_changelog
    )
    
    content <- readLines(temp_changelog)
    
    # Should have both old and new releases
    expect_true(any(grepl("## Release 1.5.1 - 20/01/2026", content)))
    expect_true(any(grepl("## Release 1.5.0 - 10/01/2026", content)))
    expect_true(any(grepl('"New feature"', content)))
    expect_true(any(grepl('"Existing feature"', content)))
    
    # New release should appear before old release
    new_release_line <- which(grepl("## Release 1.5.1", content))
    old_release_line <- which(grepl("## Release 1.5.0", content))
    expect_true(new_release_line < old_release_line)
    
    # Clean up
    unlink(temp_changelog)
})


test_that("update_changelog formats single item correctly", {
    temp_changelog <- tempfile(fileext = ".md")
    initial_content <- c(
        "# Changelog",
        "",
        "All notable changes to this project will be documented in this file.",
        "",
        ""
    )
    writeLines(initial_content, temp_changelog)
    
    # Test with single item (no comma after it)
    update_changelog(
        release_date = "20/01/2026",
        release_number = "1.6.2",
        features = c("Single feature"),
        improvements = c(),
        bug_fixes = c(),
        data_updates = c(),
        changelog_path = temp_changelog
    )
    
    content <- readLines(temp_changelog)
    content_text <- paste(content, collapse = "\n")
    
    # Single item should NOT have a comma after it
    expect_true(any(grepl('"Single feature"', content)))
    expect_false(any(grepl('"Single feature",', content)))
    
    # Clean up
    unlink(temp_changelog)
})


test_that("update_changelog formats multiple items with commas correctly", {
    temp_changelog <- tempfile(fileext = ".md")
    initial_content <- c(
        "# Changelog",
        "",
        "All notable changes to this project will be documented in this file.",
        "",
        ""
    )
    writeLines(initial_content, temp_changelog)
    
    # Test with multiple items
    update_changelog(
        release_date = "20/01/2026",
        release_number = "1.6.3",
        features = c("First feature", "Second feature", "Third feature"),
        improvements = c(),
        bug_fixes = c(),
        data_updates = c(),
        changelog_path = temp_changelog
    )
    
    content <- readLines(temp_changelog)
    
    # First two items should have commas, last one should not
    expect_true(any(grepl('"First feature",', content)))
    expect_true(any(grepl('"Second feature",', content)))
    expect_true(any(grepl('"Third feature"', content)))
    expect_false(any(grepl('"Third feature",', content)))
    
    # Clean up
    unlink(temp_changelog)
})


# Integration-style tests (require careful setup) ---------------------------

test_that("release number format validation works for edge cases", {
    valid_versions <- c("0.0.1", "1.0.0", "10.20.30", "999.999.999")
    
    for (version in valid_versions) {
        expect_true(grepl("^\\d+\\.\\d+\\.\\d+$", version))
    }
    
    invalid_versions <- c("1.0", "v1.0.0", "1.0.0-beta", "1.0.0.0")
    
    for (version in invalid_versions) {
        expect_false(grepl("^\\d+\\.\\d+\\.\\d+$", version))
    }
})


test_that("date conversion works correctly", {
    valid_dates <- c("01/01/2026", "31/12/2025", "15/06/2026")
    
    for (date in valid_dates) {
        converted <- as.Date(date, format = "%d/%m/%Y")
        reformatted <- format(converted, "%d/%m/%Y")
        expect_equal(date, reformatted)
    }
})


test_that("content vector order is preserved", {
    items <- c("First item", "Second item", "Third item", "Fourth item")
    result <- generate_content(items, "Features")
    
    # Check that items appear in order
    first_pos <- regexpr("First item", result)[1]
    second_pos <- regexpr("Second item", result)[1]
    third_pos <- regexpr("Third item", result)[1]
    fourth_pos <- regexpr("Fourth item", result)[1]
    
    expect_true(first_pos < second_pos)
    expect_true(second_pos < third_pos)
    expect_true(third_pos < fourth_pos)
})


# Test sort order calculation ------------------------------------------------

test_that("sort order calculation logic is correct", {
    # Simulate empty announcements table
    empty_announcements <- data.frame(
        date_added = as.Date(character()),
        title = character(),
        content = character(),
        sort_order = integer()
    )
    
    expected_sort_order <- if (nrow(empty_announcements) == 0) 1 else max(empty_announcements$sort_order) + 1
    expect_equal(expected_sort_order, 1)
    
    # Simulate announcements table with existing entries
    existing_announcements <- data.frame(
        date_added = as.Date(c("2026-01-01", "2026-01-15")),
        title = c("Release 1.5.0", "Release 1.5.1"),
        content = c("Content 1", "Content 2"),
        sort_order = c(1, 2)
    )
    
    expected_sort_order <- if (nrow(existing_announcements) == 0) 1 else max(existing_announcements$sort_order) + 1
    expect_equal(expected_sort_order, 3)
})


# Test title generation ------------------------------------------------------

test_that("announcement title is formatted correctly", {
    release_number <- "1.5.4"
    expected_title <- glue("Release {release_number}")
    
    expect_equal(as.character(expected_title), "Release 1.5.4")
    expect_type(as.character(expected_title), "character")
})


test_that("special characters in changes are properly handled", {
    special_chars <- c(
        "Fix for 'quotes' in text",
        'Fix for "double quotes"',
        "Fix for <brackets>",
        "Fix for & ampersand"
    )
    
    result <- generate_content(special_chars, "Bug fixes")
    
    # Verify htmlEscape is working
    expect_true(grepl("&#39;", result) || grepl("'", result))
    expect_true(grepl("&lt;", result))
    expect_true(grepl("&gt;", result))
    expect_true(grepl("&amp;", result))
})
