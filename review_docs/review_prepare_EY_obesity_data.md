# Review of `prepare_EY_obesity_data.R`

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

- [Y] **Documentation**: Line 5 too long, break up
- [Y] **Libraries**: Are all libraries at the top of the script necessary? No, see next comment
- [Y] **Modularisation**: Code needs converting to a function and put in `qa_data_functions.r`
- [Y] **QA Checks**: Line 89-92 manually add city of London and Isles of Scilly, chcek if they are in the new release.
- [Y] **QA Checks**: When developing the new function include if statements to check that correct number of LA's, MSOAs, etc. Consider using `check_missing_area_codes()` from functions. Note, update to `check_missing_area_codes()` to include MSOA's may not have been merged into build so check that has before preceding.
- [Y] **Unit Tests**: Once function is created, create unit tests for it 
- [Y] **Trailing line**: Line 115 (last one), too long - break up
- [Y] **QA Report**: check all URN codes should be in there
- [Y] **Check the function actually works**: Manually calculate some values for each region to check the values are correct




