# Review of `prepare_area_send.R`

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

### Script Comments

- [Y] **Documentation**: Add link to the data at the top for ease of access. Also break up description for ease if reading
- [Y] **Choice of writing function**: Line 23, Why use write_excel_csv()? maybe switch to normal write_csv()
- [Y] **Trailing Line**: Line 43, too long break up.
- [Y] **Update Data**: Update data

### `filter_exclusions_suspensions_data()` Comments

- [Y] **Consistent Formatting**: Line 2741-2742, could change for a %in% ifelse() statement to reduce number of lines
- [Y] **QA check**: line 2745,utalise `combine_yorkshire_NE_LA()` function in `qa_data_functions.r` to convert LA codes "E12000003" and "E12000001" to "E12000099". **If not there**, rebase build.
- [Y] **Commented out code**: Line 2772 - 2782, Lines are commented out, check if they should be uncommented or delete
- [Y] **QA Checks**: Add if statement to check data is removed of NA's, and correct length etc
- [Y] **Unnit Tests**: Create Unit tests for thge function
- [Y] **Update QA report**