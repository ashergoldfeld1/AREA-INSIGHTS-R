rm(list =ls())

library(testthat)

source("./helpers/constants.R")
source("./helpers/helper_functions.R")
source("./helpers/qa_functions.R")
source("./helpers/prep_data_functions.R")
source("./announcements/announcements_functions.R")
source("./insights/insights_functions.R")


test_dir("./tests/testthat/function_test_files")
test_dir("./tests/testthat/prepare_test_files")
test_dir("./tests/testthat/helper_functions_test_files")
test_dir("./tests/testthat/insights_functions_tests")