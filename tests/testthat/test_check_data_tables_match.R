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
    colC = c(1, 1, NA, 2),
    colB = c("A", "B", "B", "C")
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
        expect_equal(
            results$results[[2]]$table,
            data.frame(
                join_col = "C",
                colA.ai = 2,
                colA.source = 3
            )
        )
        expect_equal(
            results$results[[3]]$table,
            data.frame(
                join_col = "C",
                colB.ai = "B",
                colB.source = "C"
            )
        )
    }
)


test_that(
    "Warning with NULL/NA values",
    {
        results <- check_data_tables_match(ai_data_NA, ai_data_NA, "join_col")
        expect_false(results$pass)
        expect_equal(
            results$results[[2]]$table,
            data.frame(
                join_col = "C",
                colA.ai = NA_real_,
                colA.source = NA_real_
            )
        )
        expect_warning(check_data_tables_match(ai_data_NA, ai_data_NA, "join_col"))
    }
)


test_that(
    "Error when column names don't match",
    expect_error(check_data_tables_match(ai_data, source_data_col_mismatch, "join_col"))
)
