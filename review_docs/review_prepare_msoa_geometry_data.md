# Review of `prepare_msoa_geometry`

**Reviewed by**: Carmel Howe 24/12/25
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

### `prepare_msoa_geometry_data.R`

- [ ] **Documentation**: Add more intro to the top of the file. including where to download source files from
- [ ] **Modularisation**: Code needs converting to a function and put in `qa_data_functions.r`
- [ ] **Save location**: Line 44 save the outfile in he output folder
- [ ] **Consistency**: line 76 use `write_csv` function instead
- [ ] **constants.R**: the call to set up the connection to the db is in constants.R so line 82 can be removed. Change instances of `daisy` to `daisy_area_insights_staging`. Line 79 and 80 package imports can be removed
- [ ] **Comments**: Clarify what line 84 means. I dont think we are doing anything with local authority boundaries in this file
- [ ] **Trailing line**: Line 75 (last one), too long - break up
- [ ] **Unit Tests**: Once function is created, create unit tests for it 


### `qa_database_report.Rmd`

- [ ] Msoa table needs including in the QA report