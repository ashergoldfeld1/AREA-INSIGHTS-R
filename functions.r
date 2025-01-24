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
