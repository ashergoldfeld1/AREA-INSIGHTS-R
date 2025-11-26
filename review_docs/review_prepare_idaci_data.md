# Review template

**Reviewed by**: Asher, 20/11/25
**Actioned by**: Asher, 20/11/25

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

- [X] **Create unit tests** Done AG, saved under `test_prepare_idaci_data.r`.
- [ ] **Sensitivity** The function `prep_idaci_score_download()` is sensitive to column naming, ensure that new downloaded data is consistent in naming of columns.
- [X] **Naming Clarity** In `qa_database_report.Rmd`, line 1188, the data frame downloaded from the database is called area_idaci and the one calculated from downloaded data is called idaci_download. Suggest to rename to ensure clarity of which data frame is from which source.



