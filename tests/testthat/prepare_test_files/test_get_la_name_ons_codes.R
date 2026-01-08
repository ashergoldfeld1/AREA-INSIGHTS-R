library(testthat)
library(mockery)
library(DBI)
library(dplyr)

# ---- Unit tests with mocked database connection ----

test_that(
    "Function returns a data frame (mocked)",
    {
        # Create mock data
        mock_data <- data.frame(
            la_name = c("Birmingham", "Leeds", "Manchester"),
            ons_code = c("E08000025", "E08000035", "E08000003")
        )
        
        # Mock the database functions
        mock_conn <- list()
        
        stub(get_la_name_ons_codes, 'dbConnect', mock_conn)
        stub(get_la_name_ons_codes, 'tbl', mock_data)
        stub(get_la_name_ons_codes, 'collect', function(x) x)
        
        result <- get_la_name_ons_codes()
        expect_true(inherits(result, "data.frame"))
    }
)

test_that(
    "Function returns expected column names (mocked)",
    {
        mock_data <- data.frame(
            la_name = c("Birmingham", "Leeds"),
            ons_code = c("E08000025", "E08000035"),
            dfe_code = c(330, 383)
        )
        
        mock_conn <- list()
        
        stub(get_la_name_ons_codes, 'dbConnect', mock_conn)
        stub(get_la_name_ons_codes, 'tbl', mock_data)
        stub(get_la_name_ons_codes, 'collect', function(x) x)
        
        result <- get_la_name_ons_codes()
        expect_true("la_name" %in% colnames(result))
        expect_true("ons_code" %in% colnames(result))
    }
)

test_that(
    "Function returns correct number of rows (mocked)",
    {
        # Create mock data with LA_COUNT rows
        mock_data <- data.frame(
            la_name = paste0("LA_", 1:LA_COUNT),
            ons_code = paste0("E", sprintf("%08d", 1:LA_COUNT))
        )
        
        mock_conn <- list()
        
        stub(get_la_name_ons_codes, 'dbConnect', mock_conn)
        stub(get_la_name_ons_codes, 'tbl', mock_data)
        stub(get_la_name_ons_codes, 'collect', function(x) x)
        
        result <- get_la_name_ons_codes()
        expect_equal(nrow(result), LA_COUNT)
    }
)

test_that(
    "ONS codes follow expected format (mocked)",
    {
        mock_data <- data.frame(
            la_name = c("Birmingham", "Leeds", "Manchester"),
            ons_code = c("E08000025", "E08000035", "E08000003")
        )
        
        mock_conn <- list()
        
        stub(get_la_name_ons_codes, 'dbConnect', mock_conn)
        stub(get_la_name_ons_codes, 'tbl', mock_data)
        stub(get_la_name_ons_codes, 'collect', function(x) x)
        
        result <- get_la_name_ons_codes()
        expect_true(all(grepl("^E", result$ons_code)))
    }
)

test_that(
    "Function handles database connection correctly (mocked)",
    {
        mock_data <- data.frame(
            la_name = c("Test LA"),
            ons_code = c("E00000001")
        )
        
        # Track if dbConnect was called with correct parameters
        connect_called <- FALSE
        mock_conn <- list()
        
        mock_dbConnect <- mock(mock_conn, cycle = TRUE)
        stub(get_la_name_ons_codes, 'dbConnect', mock_dbConnect)
        stub(get_la_name_ons_codes, 'tbl', mock_data)
        stub(get_la_name_ons_codes, 'collect', function(x) x)
        
        result <- get_la_name_ons_codes()
        
        # Verify dbConnect was called
        expect_called(mock_dbConnect, 1)
        # Verify it was called with expected arguments
        expect_args(mock_dbConnect, 1, odbc::odbc(), "daisy", database = "area_insights_staging", 
                    driver = "ODBC Driver 17 for SQL Server")
    }
)

test_that(
    "Function queries correct table (mocked)",
    {
        mock_data <- data.frame(
            la_name = c("Test LA"),
            ons_code = c("E00000001")
        )
        
        mock_conn <- list()
        mock_tbl <- mock(mock_data, cycle = TRUE)
        
        stub(get_la_name_ons_codes, 'dbConnect', mock_conn)
        stub(get_la_name_ons_codes, 'tbl', mock_tbl)
        stub(get_la_name_ons_codes, 'collect', function(x) x)
        
        result <- get_la_name_ons_codes()
        
        # Verify tbl was called
        expect_called(mock_tbl, 1)
    }
)

test_that(
    "Function calls collect() to retrieve data (mocked)",
    {
        mock_data <- structure(
            data.frame(
                la_name = c("Test LA"),
                ons_code = c("E00000001")
            ),
            class = c("tbl_dbi", "tbl", "data.frame")
        )
        
        mock_conn <- list()
        mock_collect <- mock(as.data.frame(mock_data), cycle = TRUE)
        
        stub(get_la_name_ons_codes, 'dbConnect', mock_conn)
        stub(get_la_name_ons_codes, 'tbl', mock_data)
        stub(get_la_name_ons_codes, 'collect', mock_collect)
        
        result <- get_la_name_ons_codes()
        
        # Verify collect was called
        expect_called(mock_collect, 1)
    }
)

test_that(
    "Function returns no NA values (mocked)",
    {
        mock_data <- data.frame(
            la_name = c("Birmingham", "Leeds", "Manchester"),
            ons_code = c("E08000025", "E08000035", "E08000003")
        )
        
        mock_conn <- list()
        
        stub(get_la_name_ons_codes, 'dbConnect', mock_conn)
        stub(get_la_name_ons_codes, 'tbl', mock_data)
        stub(get_la_name_ons_codes, 'collect', function(x) x)
        
        result <- get_la_name_ons_codes()
        expect_false(any(is.na(result$la_name)))
        expect_false(any(is.na(result$ons_code)))
    }
)


# ---- Integration tests with real db ----

test_that(
    "Function returns unique LA names (integration)",
    {
        skip_if_not(DBI::dbCanConnect(odbc::odbc(), "daisy", database = "area_insights_staging"),
                    "Database connection not available")
        
        result <- get_la_name_ons_codes()
        expect_equal(nrow(result), n_distinct(result$la_name))
    }
)
