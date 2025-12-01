# Review of `prepare_fes_destinations_data.R`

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

- [Y] **Docstring**: Docstring too long, break up
- [Y] **Trailing line**: Line 56, last line too long, breakup.

### `prep_fes_destinations_download()` Comments

- [Y] **Unnecessary Parameter**: Remove `daisy_area_insights_staging` parameter as this is defined later on the function. Not needed for this function.
  - CH could make this join to get area code a function
- [Y] **Documentation**: Currently written as *Inputs* and *Outputs*. Update to have arguments and result section instead. 
- [Y] **Clarity**: Line 3189, `la_codes |> select(dfe_code, ons_code)`, add a breakline after the pipe for clarity
- [-] **Remove Code**: I think lines 3219 and 3220 are unecessary. I believe the select function will just grab the column you specify. No need to specify -code_urn and _RECTYPE as these won't be selected anyways.
  - CH - I think the purpose is to reorder so have ons_code at the beginning then all the other columns and then finally remove the 2 we arent interested in. You are right that select brings the columns you specify but this ensure we dont have to list out all the column names
- [Y] **Step 7**: Instead of 4 sepearete tibbles, just combine to 1 tibble for reduction of code.  
- [ ] **Unit tests**: Create Unit test for function