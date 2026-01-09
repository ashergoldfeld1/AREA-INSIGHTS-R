# Review of `Review_prepare_population_estimate_data`

**Reviewed by**: Edward Giles, 21/11/2025
**Actioned by**: Asher Goldfeld, 25/11/2025 and Sarath Kunaratnam 09/01/2026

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

###  Script comments
- [Y] **Data link**: Add link to data source at top for ease of access
- [Y] **Some long lines throughout**: Split accross multiple lines 

###  Function comments
- [Y] **Some long lines throughout**: Split accross multiple lines
- [Y] **Combine Regions** Line 74, utalise `combine_yorkshire_NE_regions()` function in `qa_data_functions.r` to convert LA codes "E12000003" and "E12000001" to "E12000099". **If not there**, rebase build.
- [Y] **Unit Tests**: Create Unit Tests