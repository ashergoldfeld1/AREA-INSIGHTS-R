# Review of `prepare_ey_oral_data.R`

**Reviewed by**: Asher, 21/11/25
**Actioned by**: Sarath Kunaratnam, 08/01/2026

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

- [Y] **Modularisation**: Needs rewriting into a function to store in `qa_data_functions.R`
- [Y] **Convert to Function**: Line 39, utalise `combine_yorkshire_NE_LA()` function in `qa_data_functions.r` to convert LA codes "E12000003" and "E12000001" to "E12000099". **If not there**, rebase build.
- [Y] **Incorrect Function**: Use of round(), change to half_round_up() or the correct one 
- [Y] **Style**: This script uses dplyr pipes "%>%", convert to base "|>"
- [Y] **QA Checks**: Add NA and correct row scripts
- [Y] **Line to long**: Break line 110 into multiple lines
- [Y] **Create Unit tests**: Once function is created and then create unit tests for it
