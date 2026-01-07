# Review of `prepare_dfe_spc_data_cross_border_movement.R`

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

- [X] **Clarity**: Copy link to data set in description at the top of the script to allow ease of access to data release.
- [Y] **Function Conversion**: utalise `combine_yorkshire_NE_LA()` function in `qa_data_functions.r` to convert LA codes "E12000003" and "E12000001" to "E12000099". **If not there**, rebase build.
- [Y] **Unit Tests**: Need creating for `prep_cross_border_movement_data()`

