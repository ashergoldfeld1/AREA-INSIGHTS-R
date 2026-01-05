# Review of `prepare_attainment_data.R`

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

Reviewed by Asher Goldfeld
Actioned by Sarath Kunaratnam

### Script Comments

- [Y] **Documentation**: Add documentation at top of script, including all data sources.
- [Y] **Trailing Lines**: Lines 93, 107, 121, 135 all too long, break up

### `arrange_phonics_data()` Comments

- [Y] **Docstring**: In args section, incorrect name for the parameter supplied. Change filtered_data to dfe_data to be consistent.
- [Y] **Yorkshire + NE**, Line 2563, utilise `combine_yorkshire_NE_LA()` function in `qa_data_functions.r` to convert LA codes "E12000003" and "E12000001" to "E12000099". **If not there**, rebase build.
- [Y] **Unit Tests**: Make Unit tests

### `arrange_multiplication_tables_data()` Comments

- [Y] **Docstring**: In args section, incorrect name for the parameter supplied. Change filtered_data to dfe_data to be consistent.
- [Y] **Unit Tests**: Make Unit tests

### `arrange_key_stage_2_data()` Comments

- [Y] **Docstring**: In args section, incorrect name for the parameter supplied. Change filtered_data to dfe_data to be consistent.
- [Y] **Yorkshire + NE**, Line 2446, utilise `combine_yorkshire_NE_LA()` function in `qa_data_functions.r` to convert LA codes "E12000003" and "E12000001" to "E12000099". **If not there**, rebase build.
- [Y] **Trailing line**: Line 2470, too long break up
- [Y] **Unit Tests**: Make Unit tests

### `arrange_key_stage_4_data()` Comments

- [Y] **Yorkshire + NE**, Line 2620, utilise `combine_yorkshire_NE_LA()` function in `qa_data_functions.r` to convert LA codes "E12000003" and "E12000001" to "E12000099". **If not there**, rebase build.
- [X] **Remove Line 2605**, Don't need to assign pipe to variable `test`. Just have pipe as is and it will return it (Not applicable)
- [Y] **Unit Tests**: Make Unit tests