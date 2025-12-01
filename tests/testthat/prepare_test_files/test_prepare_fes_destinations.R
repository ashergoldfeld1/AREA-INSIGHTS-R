library(testthat)
library(mockery)
library(DBI)
library(dplyr)

test_that("prep_fes_destinations_download filters to LA and NAT records only", {
    # Create mock input data with different RECTYPE
    mock_input <- data.frame(
        LEA = c("201", "202", "999"),
        ALL_COHORT = c("100", "200", "500"),
        ALL_PROGRESSED = c("80", "150", "400"),
        ALL_APPREN = c("10", "20", "50"),
        ALL_HE = c("50", "100", "300"),
        ALL_TOP3RD = c("20", "40", "120"),
        ALL_HTECH = c("5", "10", "20"),
        RECTYPE = c("LA", "", "NAT"),
        stringsAsFactors = FALSE
    )
    
    # Mock the database lookup
    mock_la_codes <- data.frame(
        dfe_code = c("201", "999"),
        ons_code = c("E06000001", "E92000001"),
        stringsAsFactors = FALSE
    )
    
    stub(prep_fes_destinations_download, 'tbl', mock_la_codes)
    stub(prep_fes_destinations_download, 'collect', function(x) mock_la_codes)
    
    result <- prep_fes_destinations_download(mock_input)
    
    # Should only include LA and NAT records (not blank)
    # Plus 4 manually added missing areas
    expect_equal(nrow(result), 6)  # 2 filtered + 4 missing areas
    expect_true(all(result$ons_code %in% c("E06000001", "E92000001", "E06000063", "E06000064", "E06000053", "E09000001")))
})

test_that("prep_fes_destinations_download renames columns correctly", {
    mock_input <- data.frame(
        LEA = c("201"),
        ALL_COHORT = c("100"),
        ALL_PROGRESSED = c("80"),
        ALL_APPREN = c("10"),
        ALL_HE = c("50"),
        ALL_TOP3RD = c("20"),
        ALL_HTECH = c("5"),
        RECTYPE = c("LA"),
        stringsAsFactors = FALSE
    )
    
    mock_la_codes <- data.frame(
        dfe_code = c("201"),
        ons_code = c("E06000001"),
        stringsAsFactors = FALSE
    )
    
    stub(prep_fes_destinations_download, 'tbl', mock_la_codes)
    stub(prep_fes_destinations_download, 'collect', function(x) mock_la_codes)
    
    result <- prep_fes_destinations_download(mock_input)
    
    expected_cols <- c("ons_code", "number_of_learners", 
                      "progressing_to_higher_education_or_training",
                      "higher_apprenticeships", "degrees_all",
                      "degrees_at_top_third_higher_education_institutions",
                      "other_study_at_level_4_or_5")
    
    expect_true(all(expected_cols %in% colnames(result)))
    expect_false("LEA" %in% colnames(result))
    expect_false("code_urn" %in% colnames(result))
    expect_false("RECTYPE" %in% colnames(result))
})

test_that("prep_fes_destinations_download converts 'SP' to 0", {
    mock_input <- data.frame(
        LEA = c("201", "202"),
        ALL_COHORT = c("100", "SP"),
        ALL_PROGRESSED = c("sp", "150"),
        ALL_APPREN = c("10", "SP"),
        ALL_HE = c("50", "100"),
        ALL_TOP3RD = c("SP", "40"),
        ALL_HTECH = c("5", "10"),
        RECTYPE = c("LA", "LA"),
        stringsAsFactors = FALSE
    )
    
    mock_la_codes <- data.frame(
        dfe_code = c("201", "202"),
        ons_code = c("E06000001", "E06000002"),
        stringsAsFactors = FALSE
    )
    
    stub(prep_fes_destinations_download, 'tbl', mock_la_codes)
    stub(prep_fes_destinations_download, 'collect', function(x) mock_la_codes)
    
    result <- prep_fes_destinations_download(mock_input)
    
    # Find the rows corresponding to our input (not the manually added missing areas)
    la_rows <- result[result$ons_code %in% c("E06000001", "E06000002"), ]
    
    # Check that SP values were converted to 0
    expect_equal(la_rows$progressing_to_higher_education_or_training[la_rows$ons_code == "E06000001"], 0)
    expect_equal(la_rows$number_of_learners[la_rows$ons_code == "E06000002"], 0)
    expect_equal(la_rows$higher_apprenticeships[la_rows$ons_code == "E06000002"], 0)
    expect_equal(la_rows$degrees_at_top_third_higher_education_institutions[la_rows$ons_code == "E06000001"], 0)
})

test_that("prep_fes_destinations_download removes percentage signs", {
    mock_input <- data.frame(
        LEA = c("201"),
        ALL_COHORT = c("100"),
        ALL_PROGRESSED = c("80%"),
        ALL_APPREN = c("10%"),
        ALL_HE = c("50%"),
        ALL_TOP3RD = c("20%"),
        ALL_HTECH = c("5%"),
        RECTYPE = c("LA"),
        stringsAsFactors = FALSE
    )
    
    mock_la_codes <- data.frame(
        dfe_code = c("201"),
        ons_code = c("E06000001"),
        stringsAsFactors = FALSE
    )
    
    stub(prep_fes_destinations_download, 'tbl', mock_la_codes)
    stub(prep_fes_destinations_download, 'collect', function(x) mock_la_codes)
    
    result <- prep_fes_destinations_download(mock_input)
    
    la_row <- result[result$ons_code == "E06000001", ]
    
    # All values should be numeric without % signs
    expect_equal(la_row$progressing_to_higher_education_or_training, 80)
    expect_equal(la_row$higher_apprenticeships, 10)
    expect_equal(la_row$degrees_all, 50)
    expect_equal(la_row$degrees_at_top_third_higher_education_institutions, 20)
    expect_equal(la_row$other_study_at_level_4_or_5, 5)
})

test_that("prep_fes_destinations_download converts all data columns to numeric", {
    mock_input <- data.frame(
        LEA = c("201"),
        ALL_COHORT = c("100"),
        ALL_PROGRESSED = c("80"),
        ALL_APPREN = c("10"),
        ALL_HE = c("50"),
        ALL_TOP3RD = c("20"),
        ALL_HTECH = c("5"),
        RECTYPE = c("LA"),
        stringsAsFactors = FALSE
    )
    
    mock_la_codes <- data.frame(
        dfe_code = c("201"),
        ons_code = c("E06000001"),
        stringsAsFactors = FALSE
    )
    
    stub(prep_fes_destinations_download, 'tbl', mock_la_codes)
    stub(prep_fes_destinations_download, 'collect', function(x) mock_la_codes)
    
    result <- prep_fes_destinations_download(mock_input)
    
    la_row <- result[result$ons_code == "E06000001", ]
    
    # Check all data columns are numeric
    expect_true(is.numeric(la_row$number_of_learners))
    expect_true(is.numeric(la_row$progressing_to_higher_education_or_training))
    expect_true(is.numeric(la_row$higher_apprenticeships))
    expect_true(is.numeric(la_row$degrees_all))
    expect_true(is.numeric(la_row$degrees_at_top_third_higher_education_institutions))
    expect_true(is.numeric(la_row$other_study_at_level_4_or_5))
})

test_that("prep_fes_destinations_download assigns E92000001 to NAT records", {
    mock_input <- data.frame(
        LEA = c("999"),
        ALL_COHORT = c("10000"),
        ALL_PROGRESSED = c("8000"),
        ALL_APPREN = c("1000"),
        ALL_HE = c("5000"),
        ALL_TOP3RD = c("2000"),
        ALL_HTECH = c("500"),
        RECTYPE = c("NAT"),
        stringsAsFactors = FALSE
    )
    
    mock_la_codes <- data.frame(
        dfe_code = character(0),
        ons_code = character(0),
        stringsAsFactors = FALSE
    )
    
    stub(prep_fes_destinations_download, 'tbl', mock_la_codes)
    stub(prep_fes_destinations_download, 'collect', function(x) mock_la_codes)
    
    result <- prep_fes_destinations_download(mock_input)
    
    # Check that national record has E92000001
    expect_true("E92000001" %in% result$ons_code)
    nat_row <- result[result$ons_code == "E92000001", ]
    expect_equal(nat_row$number_of_learners, 10000)
})

test_that("prep_fes_destinations_download joins with LA codes lookup", {
    mock_input <- data.frame(
        LEA = c("201", "202", "203"),
        ALL_COHORT = c("100", "200", "300"),
        ALL_PROGRESSED = c("80", "150", "250"),
        ALL_APPREN = c("10", "20", "30"),
        ALL_HE = c("50", "100", "150"),
        ALL_TOP3RD = c("20", "40", "60"),
        ALL_HTECH = c("5", "10", "15"),
        RECTYPE = c("LA", "LA", "LA"),
        stringsAsFactors = FALSE
    )
    
    mock_la_codes <- data.frame(
        dfe_code = c("201", "202", "203"),
        ons_code = c("E06000001", "E06000002", "E06000003"),
        stringsAsFactors = FALSE
    )
    
    stub(prep_fes_destinations_download, 'tbl', mock_la_codes)
    stub(prep_fes_destinations_download, 'collect', function(x) mock_la_codes)
    
    result <- prep_fes_destinations_download(mock_input)
    
    # Check that ONS codes were correctly assigned from lookup
    expect_true("E06000001" %in% result$ons_code)
    expect_true("E06000002" %in% result$ons_code)
    expect_true("E06000003" %in% result$ons_code)
})

test_that("prep_fes_destinations_download uses code_urn when ONS code not in lookup", {
    mock_input <- data.frame(
        LEA = c("201", "999"),
        ALL_COHORT = c("100", "200"),
        ALL_PROGRESSED = c("80", "150"),
        ALL_APPREN = c("10", "20"),
        ALL_HE = c("50", "100"),
        ALL_TOP3RD = c("20", "40"),
        ALL_HTECH = c("5", "10"),
        RECTYPE = c("LA", "LA"),
        stringsAsFactors = FALSE
    )
    
    # Lookup only has 201, not 999
    mock_la_codes <- data.frame(
        dfe_code = c("201"),
        ons_code = c("E06000001"),
        stringsAsFactors = FALSE
    )
    
    stub(prep_fes_destinations_download, 'tbl', mock_la_codes)
    stub(prep_fes_destinations_download, 'collect', function(x) mock_la_codes)
    
    result <- prep_fes_destinations_download(mock_input)
    
    # Code 999 should use its LEA code as ons_code (via coalesce)
    expect_true("999" %in% result$ons_code)
})

test_that("prep_fes_destinations_download adds missing areas with -999 flags", {
    mock_input <- data.frame(
        LEA = c("201"),
        ALL_COHORT = c("100"),
        ALL_PROGRESSED = c("80"),
        ALL_APPREN = c("10"),
        ALL_HE = c("50"),
        ALL_TOP3RD = c("20"),
        ALL_HTECH = c("5"),
        RECTYPE = c("LA"),
        stringsAsFactors = FALSE
    )
    
    mock_la_codes <- data.frame(
        dfe_code = c("201"),
        ons_code = c("E06000001"),
        stringsAsFactors = FALSE
    )
    
    stub(prep_fes_destinations_download, 'tbl', mock_la_codes)
    stub(prep_fes_destinations_download, 'collect', function(x) mock_la_codes)
    
    result <- prep_fes_destinations_download(mock_input)
    
    # Check that missing areas are present
    missing_codes <- c("E06000063", "E06000064", "E06000053", "E09000001")
    expect_true(all(missing_codes %in% result$ons_code))
    
    # Check that all missing areas have -999 for all data columns
    for (code in missing_codes) {
        missing_row <- result[result$ons_code == code, ]
        expect_equal(missing_row$number_of_learners, -999)
        expect_equal(missing_row$progressing_to_higher_education_or_training, -999)
        expect_equal(missing_row$higher_apprenticeships, -999)
        expect_equal(missing_row$degrees_all, -999)
        expect_equal(missing_row$degrees_at_top_third_higher_education_institutions, -999)
        expect_equal(missing_row$other_study_at_level_4_or_5, -999)
    }
})

test_that("prep_fes_destinations_download includes Cumberland (E06000063)", {
    mock_input <- data.frame(
        LEA = c("201"),
        ALL_COHORT = c("100"),
        ALL_PROGRESSED = c("80"),
        ALL_APPREN = c("10"),
        ALL_HE = c("50"),
        ALL_TOP3RD = c("20"),
        ALL_HTECH = c("5"),
        RECTYPE = c("LA"),
        stringsAsFactors = FALSE
    )
    
    mock_la_codes <- data.frame(
        dfe_code = c("201"),
        ons_code = c("E06000001"),
        stringsAsFactors = FALSE
    )
    
    stub(prep_fes_destinations_download, 'tbl', mock_la_codes)
    stub(prep_fes_destinations_download, 'collect', function(x) mock_la_codes)
    
    result <- prep_fes_destinations_download(mock_input)
    
    expect_true("E06000063" %in% result$ons_code)
    cumberland <- result[result$ons_code == "E06000063", ]
    expect_equal(cumberland$number_of_learners, -999)
})

test_that("prep_fes_destinations_download includes Westmorland (E06000064)", {
    mock_input <- data.frame(
        LEA = c("201"),
        ALL_COHORT = c("100"),
        ALL_PROGRESSED = c("80"),
        ALL_APPREN = c("10"),
        ALL_HE = c("50"),
        ALL_TOP3RD = c("20"),
        ALL_HTECH = c("5"),
        RECTYPE = c("LA"),
        stringsAsFactors = FALSE
    )
    
    mock_la_codes <- data.frame(
        dfe_code = c("201"),
        ons_code = c("E06000001"),
        stringsAsFactors = FALSE
    )
    
    stub(prep_fes_destinations_download, 'tbl', mock_la_codes)
    stub(prep_fes_destinations_download, 'collect', function(x) mock_la_codes)
    
    result <- prep_fes_destinations_download(mock_input)
    
    expect_true("E06000064" %in% result$ons_code)
    westmorland <- result[result$ons_code == "E06000064", ]
    expect_equal(westmorland$progressing_to_higher_education_or_training, -999)
})

test_that("prep_fes_destinations_download includes Isles of Scilly (E06000053)", {
    mock_input <- data.frame(
        LEA = c("201"),
        ALL_COHORT = c("100"),
        ALL_PROGRESSED = c("80"),
        ALL_APPREN = c("10"),
        ALL_HE = c("50"),
        ALL_TOP3RD = c("20"),
        ALL_HTECH = c("5"),
        RECTYPE = c("LA"),
        stringsAsFactors = FALSE
    )
    
    mock_la_codes <- data.frame(
        dfe_code = c("201"),
        ons_code = c("E06000001"),
        stringsAsFactors = FALSE
    )
    
    stub(prep_fes_destinations_download, 'tbl', mock_la_codes)
    stub(prep_fes_destinations_download, 'collect', function(x) mock_la_codes)
    
    result <- prep_fes_destinations_download(mock_input)
    
    expect_true("E06000053" %in% result$ons_code)
    isles <- result[result$ons_code == "E06000053", ]
    expect_equal(isles$degrees_all, -999)
})

test_that("prep_fes_destinations_download includes City of London (E09000001)", {
    mock_input <- data.frame(
        LEA = c("201"),
        ALL_COHORT = c("100"),
        ALL_PROGRESSED = c("80"),
        ALL_APPREN = c("10"),
        ALL_HE = c("50"),
        ALL_TOP3RD = c("20"),
        ALL_HTECH = c("5"),
        RECTYPE = c("LA"),
        stringsAsFactors = FALSE
    )
    
    mock_la_codes <- data.frame(
        dfe_code = c("201"),
        ons_code = c("E06000001"),
        stringsAsFactors = FALSE
    )
    
    stub(prep_fes_destinations_download, 'tbl', mock_la_codes)
    stub(prep_fes_destinations_download, 'collect', function(x) mock_la_codes)
    
    result <- prep_fes_destinations_download(mock_input)
    
    expect_true("E09000001" %in% result$ons_code)
    city_london <- result[result$ons_code == "E09000001", ]
    expect_equal(city_london$other_study_at_level_4_or_5, -999)
})

test_that("prep_fes_destinations_download handles mixed case 'sp' values", {
    mock_input <- data.frame(
        LEA = c("201", "202", "203"),
        ALL_COHORT = c("SP", "sp", "Sp"),
        ALL_PROGRESSED = c("80", "150", "250"),
        ALL_APPREN = c("10", "20", "30"),
        ALL_HE = c("50", "100", "150"),
        ALL_TOP3RD = c("20", "40", "60"),
        ALL_HTECH = c("5", "10", "15"),
        RECTYPE = c("LA", "LA", "LA"),
        stringsAsFactors = FALSE
    )
    
    mock_la_codes <- data.frame(
        dfe_code = c("201", "202", "203"),
        ons_code = c("E06000001", "E06000002", "E06000003"),
        stringsAsFactors = FALSE
    )
    
    stub(prep_fes_destinations_download, 'tbl', mock_la_codes)
    stub(prep_fes_destinations_download, 'collect', function(x) mock_la_codes)
    
    result <- prep_fes_destinations_download(mock_input)
    
    # All variations of SP should be converted to 0
    la_rows <- result[result$ons_code %in% c("E06000001", "E06000002", "E06000003"), ]
    expect_true(all(la_rows$number_of_learners == 0))
})

test_that("prep_fes_destinations_download returns correct row count", {
    mock_input <- data.frame(
        LEA = c("201", "202", "999"),
        ALL_COHORT = c("100", "200", "10000"),
        ALL_PROGRESSED = c("80", "150", "8000"),
        ALL_APPREN = c("10", "20", "1000"),
        ALL_HE = c("50", "100", "5000"),
        ALL_TOP3RD = c("20", "40", "2000"),
        ALL_HTECH = c("5", "10", "500"),
        RECTYPE = c("LA", "LA", "NAT"),
        stringsAsFactors = FALSE
    )
    
    mock_la_codes <- data.frame(
        dfe_code = c("201", "202"),
        ons_code = c("E06000001", "E06000002"),
        stringsAsFactors = FALSE
    )
    
    stub(prep_fes_destinations_download, 'tbl', mock_la_codes)
    stub(prep_fes_destinations_download, 'collect', function(x) mock_la_codes)
    
    result <- prep_fes_destinations_download(mock_input)
    
    # Should have 3 filtered records + 4 missing areas = 7 total
    expect_equal(nrow(result), 7)
})
