# Review of `prepare_funded_early_education_pub.R`

**Reviewed by**: Asher, 24/11/2025
**Actioned by**: Carmel, 26/11/2025 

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

- [Y] **Change use**: line 10, swap to just write library(janitor) rather then use(...)
- [Y] **Trailing line**: Line 30 too long, break over two lines
- [Y] **Trailing line**: Line 49 too long, break over two lines
- [Y] **Trailing line**: Line 75 too long, break over two lines

### `prep_ey_pp_area_download()` Comments

- [Y] **Docstring**: Line 1141, too long break up
- [todo] **Combien Regions**: Line 1162, utalise `combine_yorkshire_NE_LA()` function in `qa_data_functions.r` to convert LA codes "E12000003" and "E12000001" to "E12000099". **If not there**, rebase build.
- [Y] **Add brackets**: Line 1197, add brackets around division to ensure correct BODMAS procedures are followed. Currently is correct but makes me feel uneasy.
- [Y] **Unit Tests**: Create unit tests

### `prep_ey_funded_takeup_download()` Comments

- [Y] **Docstring**: Line 1214, too long break up
- [todo] **Combien Regions**: Line 1142, utalise `combine_yorkshire_NE_LA()` function in `qa_data_functions.r` to convert LA codes "E12000003" and "E12000001" to "E12000099". **If not there**, rebase build.
- [Y] **Incorrect Function**: Line 1256 uses round(), replace for half_round_up()
- [Y] **Line 1266**: Not needed as we have replaced those URNs in the mutate above 
- [Y] **Incorrect Function**: Line 1301 uses round(), replace for half_round_up()
- [Y] **Incorrect Function**: Line 1302 uses round(), replace for half_round_up()
- [Y] **Incorrect Function**: Line 1303 uses round(), replace for half_round_up()
- [Y] **Unit tests**: Create Unit tests