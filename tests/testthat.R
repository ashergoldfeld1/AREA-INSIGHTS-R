rm(list =ls())

library(testthat)

source("./helpers/constants.R")
source("functions.R")
source("qa_data_functions.R")


test_dir("./tests/testthat/function_test_files")
test_dir("./tests/testthat/prepare_test_files")
