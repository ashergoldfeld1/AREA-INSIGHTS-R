library(testthat)
library(stringr)
library(dplyr)

test_that(
    "Test Function Works",
    {
        test_codes <- str_c("E",as.character(c(12000001:12000099)))
        test_codes <- combine_yorkshire_NE_regions(test_codes)
        NA_codes <- rep(NA, 8)
        NA_codes <- combine_yorkshire_NE_regions(NA_codes)
        
        expect_equal(any(which(test_codes %in% c("E12000001", "E12000003"))), FALSE)
        expect_equal(any(which(NA_codes %in% c("E12000001", "E12000003"))), FALSE)
    }
)
