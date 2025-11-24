# Review of `prepare_ey_oral_data.R`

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

- [ ] **Modularisation**: Needs rewriting into a function to store in `qa_data_functions.R`
- [ ] **Convert to Function**: Line 39, utalise `combine_yorkshire_NE_LA()` function in `qa_data_functions.r` to convert LA codes "E12000003" and "E12000001" to "E12000099". **If not there**, rebase build.
- [ ] **Incorrect Function**: Use of round(), change to half_round_up() or the correct one 
- [ ] **Style**: This script uses dplyr pipes "%>%", convert to base "|>"
- [ ] **QA Checks**: Add NA and correct row scripts
- [ ] **Line to long**: Break line 110 into multiple lines
- [ ] **Create Unit tests**: Once function is craeted and then create unit tests for it
