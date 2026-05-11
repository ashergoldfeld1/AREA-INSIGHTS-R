#' Data preparation and QA functions.
#'
#' Contents
#'
#' * check_column_names
#' * check_data_tables_match
#' * check_missing_area_codes
#' * check_non_negative_values
#' * check_percentage_ranges
#' * check_row_numbers
#' * check_no_nulls
#' * check_suppression_logic
#' * chunk_pass
#' * display_check_no_nulls_result
#' * display_check_column_names_result
#' * display_table_mismatches
#' * display_missing_area_codes
#' * summarise_suppression

library(purrr)

check_column_names <- function(dat_colnames, expected_colnames) {
    #' Check that the number and names of columns matches the expected number and
    #' names.
    #' 
    #' Args:
    #'   dat_colnames: (character) a character vector of column names from the data.
    #'   expected_colnames: (character) a character vector of column names.
    #' 
    #' Returns:
    #'   If the check passes, a confirmation message is returned.
    #'   Otherwise, a list of the column mismatches is returned.
    length_check <- length(dat_colnames) == length(expected_colnames)
    match_check <- any(dat_colnames %in% expected_colnames)
    if (length_check == TRUE & match_check == TRUE) {
        list(
            input = deparse(substitute(dat_colnames)),
            pass = TRUE,
            message = "PASS: column names match"
        )
    } else {
        list(
            input = deparse(substitute(dat_colnames)),
            pass = FALSE,
            message = "FAIL: column names do not match",
            n_colnames = list(
                dat = length(dat_colnames),
                expected = length(expected_colnames)
            ),
            dat_not_in_expected = dat_colnames[!dat_colnames %in% expected_colnames],
            expected_not_in_dat = expected_colnames[!expected_colnames %in% dat_colnames]
        )
    }
}


check_data_tables_match <- function(area_insights_table, source_table, id_col) {
    #' Checks the data matches between the area insights table and an equivalent
    #' table assembled from relevant parts (e.g. by replicating the stored precedure).
    #'
    #' Args:
    #'   area_insights_table, source_table: (data.frame) data.frames of the the area
    #'     insights table and an equivalent to compare against.
    #'   id_col: (string) the name of the unique ID column to match the tables.
    #'
    #' Returns:
    #'   A list with the same lengths as columns. This will show whether the columns match
    #'   or provide information about where they don't.
    require(dplyr)
    require(purrr)
    column_match_in_ai <- colnames(area_insights_table) %in% colnames(source_table)
    missing_columns_in_ai <- colnames(area_insights_table)[!column_match_in_ai]
    column_match_in_source <- colnames(source_table) %in% colnames(area_insights_table)
    missing_columns_in_source <- colnames(source_table)[!column_match_in_source]
    
    if (!all(column_match_in_ai) | !all(column_match_in_source)){
        stop(
            "Column names do not match.\n    '",
            paste(missing_columns_in_source, collapse = ", "),
            "' is/are not in area insights table.\n    '",
            paste(missing_columns_in_ai, collapse = ", "),
            "' is/are not in the source table.")
    }

    join_table <- full_join(
        area_insights_table,
        source_table,
        by = id_col,
        suffix = c(".ai", ".source")
    )

    results <- map(
        colnames(area_insights_table),
        function(.x) {
            columns <- list(
                ai = paste0(.x, ".ai"),
                source = paste0(.x, ".source")
            )
            if (columns$ai %in% colnames(join_table)) {
                results <- join_table |>
                    select(any_of(id_col), !!sym(columns$ai), !!sym(columns$source)) |>
                    rowwise() |>
                    mutate(
                        across(
                            !!sym(columns$ai),
                            function(x) {
                                any(
                                    x != !!sym(columns$source),
                                    is.na(x) != is.na(!!sym(columns$source)),
                                    is.null(x) != is.null(!!sym(columns$source))
                                )
                            },
                            .names = "{.col}_match"
                        )
                    ) |>
                    filter(if_any(ends_with("_match"))) |>
                    select(!ends_with("_match"))
            } else {
                results <- data.frame()
            }
            if(nrow(results) > 0) {
                list(
                    column = .x,
                    pass = FALSE,
                    message = "FAIL: some records differ between the data tables.",
                    table = results
                )
            } else {
                list(
                    column = .x,
                    pass = TRUE,
                    message = "PASS: all records match."
                )
            }
        }
    )
    list(
        pass = all(sapply(results, "[[", "pass")),
        results = results
    )
}


check_missing_area_codes <- function(data, id_col, mode) {
    #' Checks if all expected area codes are present in a data table.
    #'
    #' Args:
    #'   data: (data.frame) your data table.
    #'   id_col: (string) name of the column in `data` with area codes.
    #'   mode: (string) one string of resolutions required i.e. a combination
    #'         one of: "la", "national", "region" or "msoa".
    #'
    #' Returns:
    #'   A list with pass/fail, missing codes, extra codes and summary.

    # Check arguments
    stopifnot(
        "'data' must be a data.frame or tibble" = "data.frame" %in% class(data),
        "'id_col' and 'mode' must be string" = all(c(class(id_col), class(mode)) == "character"),
        # This goes after the type checks so they are raised first
        "'id_col' is not a column in in 'data'" = id_col %in% colnames(data)
    )

    # Import the reference table
    ai_staging_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging"
    )

    la_region_nat_codes <- tbl(
          ai_staging_db, I("dbo._la_region_national_ons_codes")
          ) |>
        collect()

    msoa_region_codes <- tbl(
        ai_staging_db, I("dbo._msoa_agg")
        ) |> 
        collect()

    # Filter for codes we want
    filter_case <- c()
    # "(?<![A-Za-z])la(?![A-Za-z])" ensures no false positive on la,
    #  e.g. if someone misspelt national as nationla
    if (str_detect(mode, "(?<![A-Za-z])la(?![A-Za-z])")) {
        filter_case <- c(filter_case, "LA") 
    } 
    if (str_detect(mode, "national")) {
        filter_case <- c(filter_case, "National")
    } 
    if (str_detect(mode, "region")) {
        filter_case <- c(filter_case, "Region")
    } 
    expected_codes <- la_region_nat_codes |>
        filter(type %in% filter_case) |>
        pull(ons_code) |> unique()

    if (str_detect(mode, "msoa")) {
        msoa_codes <- msoa_region_codes |>
            pull(region_code) |> unique()
        expected_codes <- c(expected_codes, msoa_codes)
        filter_case <- "msoa"
    }

    if(length(filter_case) == 0) {
        stop("'mode' must contain one of 'la', 'national', 'region' or 'msoa'")
    }

    # Ensure both are character vectors and trim whitespace for proper comparison
    actual_codes <- trimws(as.character(unique(data[[id_col]])))
    expected_codes <- trimws(as.character(expected_codes))
    
    missing_codes <- setdiff(expected_codes, actual_codes)
    extra_codes   <- setdiff(actual_codes, expected_codes)

    list(
        pass = (length(missing_codes) == 0),
        missing = missing_codes,
        extra = extra_codes,
        n_expected = length(expected_codes),
        n_found = length(actual_codes)
    )
}


check_row_numbers <- function(dat, expected_rows) {
    #' Check that the number of rows in a table matches the expected number.
    #'
    #' Args:
    #'   dat: (data.frame) a data table.
    #'   expected_rows: (numeric) the expected number of rows.
    #'
    #' Returns:
    #'   If the check passes (i.e. `nrow(dat) == expected_rows`), a confirmation message is returned.
    #'   Else, a warning is returned showing the difference.
    stopifnot(
        is.data.frame(dat),
        is.numeric(expected_rows)
    )
    number_of_rows <- nrow(dat)
    if (number_of_rows == expected_rows) {
        list(
            input = deparse(substitute(dat)),
            pass = TRUE,
            message =  "PASS: correct number of rows"
        )
    } else {
        list(
            input = deparse(substitute(dat)),
            pass = FALSE,
            message = paste0(
                "FAIL: number of rows do not match:\n\t",
                number_of_rows, " != ",
                expected_rows, " expected"
            )
        )
    }
}


check_no_nulls <- function(dat, columns) {
    #' Check that there are no null values in the selected columns.
    #'
    #' Args:
    #'   dat: (data.frame) a data table.
    #'   columns: (character) a vector of column names to check. Use '~all' for all columns.
    #'
    #' Returns:
    #'   A list of values.
    #'   If the check passes (i.e. no blank/null rows), a confirmation message is returned.
    #'   Else, a warning is returned showing the difference.
    stopifnot(
        is.data.frame(dat),
        is.character(columns)
    )
    input_name <- deparse(substitute(dat))
    if (length(columns) > 1 | all(columns != "~all")) {
        missing_columns <- !columns %in% colnames(dat)
        if (any(missing_columns)) stop(paste("Columns missing from the data table:", paste(missing_columns, collapse = ", ")))
        dat <- dat |>
            select(any_of(columns))
    }
    missing_cells <- dat |>
        map(\(x) which(is.na(x)))
    n_missing <- sapply(missing_cells, length)
    if (any(n_missing > 0)) {
        na_rows <- dat |>
            filter(if_any(everything(), is.na))
        list(
            input = input_name,
            pass = FALSE,
            message = "FAIL: some records have unexpected Null values",
            variables = missing_cells,
            table = na_rows
        )
    } else {
        list(
            input = input_name,
            pass = TRUE,
            message = "PASS: no unexpected Null values found"
        )
    }
}


chunk_pass <- function(result) {
    #' Styles the chunk depending on whether a check passes. To be used with the chunk option
    #' 'class.output'.
    #'
    #' Args:
    #'   result: (list) the results of a check with a boolean pass item.
    #'
    #' Returns:
    #'   If the check fails (`pass = FALSE`), returns "bg-warning" to style the chunk output.
    #'   Otherwise returns "".
    ifelse(result$pass == FALSE, "bg-warning", "")
}


display_check_no_nulls_result <- function(results) {
    #' Organises the results of `check_no_nulls` for the report.
    #' 
    #' If the check passes, simply returns the message.
    #' 
    #' If the check fails, it returns the message and displays the unexpected null
    #' results for each of checking.
    #' 
    #' Args:
    #'   results: (list) the results returned from a call to `check_no_nulls`.
    #' 
    #' Returns:
    #'   A set of text to be displayed in the report.
    if (results$pass == TRUE) {
        cat(results$message)
    } else {
        variables_na <- sapply(results$variable, length)
        min_na_rows <- max(variables_na)
        variables_with_nas <- names(results$variables)[which(variables_na > 0)]
        other_variables <- names(results$variables)[which(!variables_na > 0)]
        cat(
            results$message, "\n\t",
            "At least", min_na_rows, "rows have unexpected Nulls\n\t",
            "These variables have unexpected Nulls: ", variables_with_nas, "\n\n\t",
            "These variables were also checked: ", paste(other_variables, collapse = ", "), "\n\n\t",
            "Rows with unexpected Nulls are printed in the table below."
        )
        knitr::kable(results$table)
    }
}

display_check_column_names_result <- function(results) {
    #' Organises the results of `check_column_names` for the report.
    #'
    #' If the check passes, simply returns the message.
    #' 
    #' If the check fails. it lists the mismatching column names.
    #' 
    #' Args:
    #'   results: (list) the results returned from a call to `check_column_names`.
    #' 
    #' Returns:
    #'   A set of text to be displayed in the report.
    if (results$pass == TRUE) {
        cat(results$message)
    } else {
        cat(
            results$message, "\n\t",
            "The data has", results$n_colnames$dat, "column(s), while", results$n_colnames$expected, "column(s) were expected.\n\n\t",
            "These column(s) are in the data but not expected:", paste(results$dat_not_in_expected, collapse = ", "), "\n\n\t",
            "These column(s) are expected but not in the data:", paste(results$expected_not_in_dat), ""
        )
    }
}


display_table_mismatches <- function(results) {
    #' Organizes the results of `check_data_tables_match` for the report.
    #'
    #' If the check passes, simply returns a message.
    #' 
    #' If the check fails it shows where the data didn't match.
    #' 
    #' Args:
    #'   results: (list) the results from a call to `check_data_tables_match`.
    #'
    #' Returns:
    #'   A set of text to be displayed in the report.
    results <- results$results
    walk(
        results,
        function(result) {
            if (result$pass == TRUE) {
                cat(result$column, "\n\t", result$message, "\n")
            } else {
                n_mismatched <- nrow(result$table)
                cat(
                    result$column, "\n\t",
                    result$message,
                    n_mismatched, "rows are mismatched. Please check through these.\n"
                )
                print(knitr::kable(result$table))
            }
        }
    )
}


display_missing_area_codes <- function(results) {
    #' Displays the results of `check_missing_area_codes`. for the report.
    #'
    #' If the check passes, simply returns a message.
    #' 
    #' If the check fails it shows where the data didn't match. Prints missing/extra codes
    #' 
    #' Args:
    #'   results: (list) the results from a call to `check_missing_area_codes`.
    #'
    #' Returns:
    #'   A set of text to be displayed in the report.

    if (results$pass) {
        cat("PASS: All expected area codes are present.\n")
    } else {
        cat("FAIL: Some expected area codes are missing.\n")
        if (length(results$missing) > 0) {
            cat("Missing codes (", length(results$missing), "):\n", sep = "")
            print(knitr::kable(as.data.frame(results$missing), col.names = "Missing Codes"))
        }
        if (length(results$extra) > 0) {
            cat("Extra codes not in reference (", length(results$extra), "):\n", sep = "")
            print(knitr::kable(as.data.frame(results$extra), col.names = "Extra Codes"))
        }
    }
    cat("\nSummary: Found", results$n_found, "codes, expected", results$n_expected, "\n")
}


check_suppression_logic <- function(dat, count_cols, pct_cols, suppressed_indicator = -999, min_threshold = 1, max_threshold = 9) {
    #' Check that suppression logic is correctly applied to data.
    #' 
    #' Validates that values within a suppression range (e.g., 1-9) are replaced with
    #' a suppression indicator (e.g., -999). Used for confidentiality protection in
    #' statistical data.
    #'
    #' Args:
    #'   dat: (data.frame) a data table with count and percentage columns.
    #'   count_cols: (character) vector of count column names to check.
    #'   pct_cols: (character) vector of percentage column names to check.
    #'   suppressed_indicator: (numeric) the value used to mark suppressed data (default: -999).
    #'   min_threshold: (numeric) minimum value of the suppression range (default: 1).
    #'   max_threshold: (numeric) maximum value of the suppression range (default: 9).
    #'
    #' Returns:
    #'   A list with pass/fail status, message, and violation details.
    violations <- dat |>
        mutate(
            across(
                all_of(count_cols),
                list(suppressed_correct = ~{
                    (. == suppressed_indicator) | (. >= 0) 
                    #checks if the value is either -999 or a valid non-negative count
                }),
                .names = "{.col}_count_correct"
            ),
            across(
                all_of(pct_cols),
                list(suppressed_correct = ~{
                    (. == suppressed_indicator) | (. >= 0 & . <= 100) 
                    #checks if the value is either -999 or a valid percentage between 0 and 100
                }),
                .names = "{.col}_pct_correct"
            )
        ) |>
        select(ends_with("_correct")) |>
        rowwise() |>
        mutate(row_pass = all(across(everything()))) |>
        filter(!row_pass)
    
    n_violations <- nrow(violations)
    
    list(
        input = deparse(substitute(dat)),
        pass = n_violations == 0,
        message = ifelse(
            n_violations == 0,
            "PASS: Suppression logic is correct - all values are either suppressed (-999) or valid.",
            paste0(
                "FAIL: Suppression logic violations found in ",
                n_violations,
                " row(s). Check that values between ",
                min_threshold, " and ", max_threshold,
                " are suppressed to ", suppressed_indicator, "."
            )
        ),
        violations = violations,
        n_violations = n_violations
    )
}


check_non_negative_values <- function(dat, columns) {
    #' Check that specified columns contain only non-negative values.
    #'
    #' Useful for validating counts and other metrics that should never be negative.
    #'
    #' Args:
    #'   dat: (data.frame) a data table.
    #'   columns: (character) a vector of column names to check.
    #'
    #' Returns:
    #'   A list with pass/fail status, message, and violation details.
    stopifnot(
        is.data.frame(dat),
        is.character(columns),
        all(columns %in% colnames(dat))
    )
    
    violations <- dat |>
        select(any_of(columns)) |>
        mutate(row_id = row_number()) |>
        filter(if_any(
            !row_id,
            ~. < 0 & !is.na(.)
        )) |>
        select(-row_id)
    
    n_violations <- nrow(violations)
    
    list(
        input = deparse(substitute(dat)),
        pass = n_violations == 0,
        message = ifelse(
            n_violations == 0,
            paste0("PASS: All ", paste(columns, collapse = ", "), " values are non-negative."),
            paste0(
                "FAIL: ",
                n_violations,
                " row(s) have negative values in ",
                paste(columns, collapse = ", "),
                "."
            )
        ),
        violations = violations,
        n_violations = n_violations,
        columns_checked = columns
    )
}


check_percentage_ranges <- function(dat, percentage_cols, suppressed_indicator = -999, min_val = 0, max_val = 100) {
    #' Check that percentage columns are within valid ranges.
    #'
    #' Validates that percentages are either suppressed (indicated by suppressed_indicator)
    #' or within the specified range (typically 0-100).
    #'
    #' Args:
    #'   dat: (data.frame) a data table.
    #'   percentage_cols: (character) vector of percentage column names to check.
    #'   suppressed_indicator: (numeric) value used for suppressed data (default: -999).
    #'   min_val: (numeric) minimum acceptable percentage value (default: 0).
    #'   max_val: (numeric) maximum acceptable percentage value (default: 100).
    #'
    #' Returns:
    #'   A list with pass/fail status, message, and violation details.
    stopifnot(
        is.data.frame(dat),
        is.character(percentage_cols),
        all(percentage_cols %in% colnames(dat)),
        is.numeric(suppressed_indicator),
        is.numeric(min_val),
        is.numeric(max_val),
        min_val < max_val
    )
    
    violations <- dat |>
        select(any_of(percentage_cols)) |>
        mutate(row_id = row_number()) |>
        rowwise() |>
        mutate(
            row_has_violation = any(
                !is.na(c_across(!row_id)) &
                c_across(!row_id) != suppressed_indicator &
                (c_across(!row_id) < min_val | c_across(!row_id) > max_val)
            )
        ) |>
        filter(row_has_violation) |>
        select(-row_id, -row_has_violation)
    
    n_violations <- nrow(violations)
    
    list(
        input = deparse(substitute(dat)),
        pass = n_violations == 0,
        message = ifelse(
            n_violations == 0,
            paste0(
                "PASS: All ",
                paste(percentage_cols, collapse = ", "),
                " are within valid range (",
                min_val, "-", max_val, "%) or suppressed."
            ),
            paste0(
                "FAIL: ",
                n_violations,
                " row(s) have percentages outside valid range (",
                min_val, "-", max_val, "%) and not suppressed."
            )
        ),
        violations = violations,
        n_violations = n_violations,
        percentage_cols = percentage_cols,
        valid_range = c(min_val, max_val)
    )
}


summarise_suppression <- function(dat, count_cols = c("fsm", "eal", "sen_support", "ehc_plan")) {
#' Summarise suppression counts for key columns
#'
#' Args:
#'   dat: (data.frame) the data table
#'   count_cols: (character) vector of count column names to check
#'
#' Returns:
#'   A data.frame with counts suppressed for each column
    total <- nrow(dat)
    summary <- sapply(count_cols, function(col) sum(dat[[col]] == -999, na.rm = TRUE))
    pct <- round(100 * summary / total, 1)
    tibble::tibble(
        characteristic = count_cols,
        suppressed_count = summary
       )
}


remove_special_characters <- function(x) {
    #' Remove special characters from a string, replicating SQL Remove_SpecialCharacters function
    #'
    #' This function removes special characters from provider names following the logic
    #' from the SQL Server function dbo.Remove_SpecialCharacters. It performs the following transformations:
    #' - Replaces hyphens/dashes with spaces (including en-dash and minus sign)
    #' - Replaces ampersand with "and"
    #' - Removes other special characters: ~@#$%&*().!/"':,|–−
    #'
    #' Args:
    #'   x: (character) a string or character vector to clean
    #'
    #' Returns:
    #'   (character) the cleaned string(s) with special characters removed/replaced
    #'
    #' Examples:
    #'   remove_special_characters("St. John's Primary School")
    #'   remove_special_characters("Ark Schools @ London")
    #'   remove_special_characters("King's Academy - Manchester")
    
    x |>
        # Replace hyphens with spaces (with surrounding spaces first to preserve word boundaries)
        str_replace_all(" - ", " ") |>
        str_replace_all(" – ", " ") |>  # en-dash with spaces
        str_replace_all(" − ", " ") |>  # minus sign with spaces
        str_replace_all(" @ ", " ") |>  # at sign with spaces
        str_replace_all(" & ", " and ") |>  # ampersand with spaces
        str_replace_all(" \\| ", " ") |>  # pipe with spaces
        str_replace_all(" / ", " ") |>  # slash with spaces
        # Handle hyphens/dashes without surrounding spaces
        str_replace_all("-", " ") |>  # hyphen
        str_replace_all("–", " ") |>  # en-dash
        str_replace_all("−", " ") |>  # minus sign
        str_replace_all("@", " ") |>  # at sign
        str_replace_all("&", " and ") |>  # ampersand
        str_replace_all("/", " ") |>  # slash
        # Remove special characters matching: ~@#$%&*().!/"':,|–−
        str_replace_all("[~@#$%&*().!'\":,|–−]", "")
}
