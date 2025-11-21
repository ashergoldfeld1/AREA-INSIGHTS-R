# Review of `prepare_ehcp_data.R`

**Reviewed by**: Asher, 21/11/25
**Actioned by**: INSERT NAME, INSERT DATE 

## Documentation

Any new code includes all the following forms of documentation:

- [ ] **Function Documentation** as docstrings within the function definition.
- [ ] **Examples** demonstrating major functionality, which runs successfully locally.

## Functionality

- [ ] **Installation**: Installation or build of the code succeeds.
- [ ] **Functionality**: Any functional claims of new code have been confirmed.
- [ ] **Automated tests**: Unit tests cover essential functions for a reasonable range
  of inputs and conditions. All tests pass on your local machine.
- [ ] **Packaging guidelines**: New code conforms to the project contribution
  guidelines.
  
---

## Review comments


### Main Script comments

- [ ] **Docstring**: At top of file, inlcude link to data source for ease of access.
- [ ] **QA Check**: Does the QA check on lin 38-42 need to be there as we have the QA_report file? If so consider changing to the function check_missing_area_codes() 
- [ ] **Trailing line**: Line 74 trails excessivly long, break up. 

### Function comments

- [ ] **QA Check**: Check line 1673, in `qa_data_functions.r` to see if still needed.
- [ ] **Ease of code read**: line 1690-1693, in `qa_data_functions.r`Combine to one dataframe rather then 4 for the rbind(...) on line 1695. 
- [ ] **QA**: Check about the population data in the function. Does db need updating everytime 
- [ ] **Add QA checks**: Add if statements to ensure correct number of rows and there are no NA's, throw error if there is. Consider using check_missing_area_codes() function from `functions.r`
- [ ] **Unit Tests**: Create unit tests for prep_ehcp_agegroup_area_download()