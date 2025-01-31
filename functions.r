# Data preparation and QA functions.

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
    if (columns != "~all") {
        missing_columns <- !columns %in% colnames(dat)
        if (missing_columns) stop("Columns missing from the ")
        dat <- dat |>
            select(columns)
    }
    missing_cells <- dat |>
        map(\(x) which(is.na(x)))
    n_missing <- sapply(missing_cells, length)
    if (any(n_missing > 0)) {
        na_rows <- dat |>
            filter(if_any(everything(), is.na))
        list(
            input = deparse(substitute(dat)),
            pass = FALSE,
            message = "FAIL: some records have unexpected Null values",
            variables = missing_cells,
            table = na_rows
        )
    } else {
        list(
            input = deparse(substitute(dat)),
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
            "These column(s) are expected by not in the data:", paste(results$expected_not_in_dat), ""
        )
    }
}
