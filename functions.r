# Data preparation and QA functions.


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
            message =  "correct number of rows"
        )
    } else {
        list(
            input = deparse(substitute(dat)),
            pass = FALSE,
            message = paste0(
                "number of rows do not match\n\t",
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
            message = "some records have unexpected Null values",
            variables = missing_cells,
            table = na_rows
        )
    } else {
        list(
            input = deparse(substitute(dat)),
            pass = TRUE,
            message = "no unexpected Null values found"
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