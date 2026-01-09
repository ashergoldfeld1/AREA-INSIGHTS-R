# Review of `prepare_dfe_spc_data.R`

**Reviewed by**: Asher Goldfeld, 21/11/25
**Actioned by**: Sarath Kunaratnam, 30/12/25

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

- [Y] **Docstring**: Top of file should include link to data location for ease of access.
- [Y] **Trailing line** Line 104 is too long, breakup

### Function Comments (`qa_data_functions.r`)

#### `prep_eal_download()`

- [Y] **Clarity**: Line 399, trails off, needs breaking up
- [Y] **QA Check**: Line 454, does a filter of 'language == "Known or believed to be other than English"' need to be added as this is in the other sections.
- [Y] **QA Check**: Line 463, utalise `combine_yorkshire_NE_LA()` function in `qa_data_functions.r` to convert LA codes "E12000003" and "E12000001" to "E12000099". **If not there**, rebase build.
- [Y] **Unit Testing**: Needs to be created

#### `prep_fsm_area_download()`

- [Y] **Trailing Line**: Line 521 too long, break up
- [Y] **Trailing Line**: Line 527 too long, break up
- [Y] **QA Check**: Line 559, utalise `combine_yorkshire_NE_LA()` function in `qa_data_functions.r` to convert LA codes "E12000003" and "E12000001" to "E12000099". **If not there**, rebase build.
- [Y] **Unit Testing**: Needs to be created

#### `prep_fsm_school_download()`

- [Y] **Unnecessary Code**: Line 1115, 'require(dplyr)' not needed as when the function file is sourced, library(dplyr) is ran anyway. If the user has not got dplyr installed, the initial sourcing of the `qa_data_functions.r` file will throw an error anyways. So no reason for this line to be here
- [Y] **Unit Testing**: Needs to be created
