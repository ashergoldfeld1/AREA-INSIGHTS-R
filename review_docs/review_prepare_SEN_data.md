# Review of `prepare_SEN_data`

**Reviewed by**: Carmel Howe, 24/12/25
**Actioned by**: Asher GOldfeld 02/01/26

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

### `prep_sen_area_download`

- [Y] **Documentation**: Check docstring
- [Y] **Combine Regions**: Line 1154, utilise `combine_yorkshire_NE_LA()` function in `qa_data_functions.r` to convert LA codes "E12000003" and "E12000001" to "E12000099".
- [Y] **NA replacement**: have suggested changing this mutate across (line 1518) to a function elsewhere. Do it here if you action this first. Include other characters e.g. 'k' or 'c'
- [Y] **dplyr pipe**: 1548 -> change to base R pipe
- [Y] **Simplifying code**: in we could use ends_with(number) or percent in the pivot_wider values_from argument.
- [ ] **Unit tests**: needed


### `prep_sen_ey_age_area_download`

- [Y] **Documentation**: Check docstring
- [Y] **Combine Regions**: Line 1610, utilise `combine_yorkshire_NE_LA()` function in `qa_data_functions.r` to convert LA codes "E12000003" and "E12000001" to "E12000099".
- [Y] **Modularisation**: use the get_population_data function from helpers/helper_functions.R instead of lines 1635-1642
- [N] **Simplifying code**: can we include the round half up with the calculations? Also there is a lot of rpeated code here so there is more efficient way of doing this in an across maybe? **AG** Don't think simplifcation is warranted due to differing denominators. 
- [Y] **Trailing line**: Line 1693 select too long - break up
- [ ] **Unit tests**: needed


### `qa_database_report.Rmd`

- [ ] For both area and age group include the area check
