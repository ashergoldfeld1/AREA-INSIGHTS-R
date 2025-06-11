ai_data <- data.frame(
    join_col = c("A", "B", "C", "D"),
    colA = c(1, 1, 2, 2),
    colB = c("A", "B", "B", "C")
)

source_data_unmatched <- data.frame(
    join_col = c("A", "B", "C", "D"),
    colA = c(1, 1, 3, 2),
    colB = c("A", "B", "C", "C")
)

ai_data_NA <- data.frame(
    join_col = c("A", "B", "C", "D"),
    colA = c(1, 1, NA, 2),
    colB = c("A", "B", "B", "C")
)

source_data_col_mismatch <- data.frame(
    join_col = c("A", "B", "C", "D"),
    colB = c("A", "B", "B", "C"),
    colC = c(1, 1, NA, 2)
)


test_that(
    "Matching data passes",
    {
        results <- check_data_tables_match(ai_data, ai_data, "join_col")
        expect_true(results$pass)
        extract_pass <- all(sapply(results$results, "[[", "pass"))
        expect_true(extract_pass)
        n_cols <- length(ai_data)
        expect_length(results$results, n_cols)
    }
)


test_that(
    "Non-matching data returns FALSE",
    {
        results <- check_data_tables_match(ai_data, source_data_unmatched, "join_col")
        expect_false(results$pass)
        extract_pass <- sapply(results$results, "[[", "pass")
        expect_equal(extract_pass, c(TRUE, FALSE, FALSE))
    }
)


test_that(
    "Warning with NULL/NA values",
    {
        results_match <- check_data_tables_match(ai_data_NA, ai_data_NA, "join_col")
        expect_true(results_match$pass)
        results_mismatch <- check_data_tables_match(ai_data, ai_data_NA, "join_col")
        expect_false(results_mismatch$pass)
    }
)


test_that(
    "Error when column names don't match",
    expect_error(check_data_tables_match(ai_data, source_data_col_mismatch, "join_col"))
)
