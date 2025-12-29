rm(list =ls())

library(testthat)

source("./helpers/constants.R")
source("./helpers/helper_functions.R")
source("functions.R")
source("qa_data_functions.R")

#' Function test files are separate to prepare test files as they test smaller individual functions in qa_data_functions.R
#' Prepare test files test the overall data preparation process


test_dir("./tests/testthat/function_test_files")
test_dir("./tests/testthat/prepare_test_files")
test_dir("./tests/testthat/helper_functions_test_files")
