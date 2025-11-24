# Review of `prepare_fes_destinations_data.R`

**Reviewed by**: Asher, 24/11/2025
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

### Script Comments

- [ ] **Docstring**: Docstring too long, break up
- [ ] **Trailing line**: Line 56, last line too long, breakup.

### `prep_fes_destinations_download()` Comments

- [ ] **Unnecessary Parameter**: Remove `daisy_area_insights_staging` parameter as this is defined later on the function. Not needed for this function.
- [ ] **Documentation**: Currently written as *Inputs* and *Outputs*. Update to have arguments and result section instead. 
- [ ] **Clarity**: Line 3189, `la_codes |> select(dfe_code, ons_code)`, add a breakline after the pipe for clarity
- [ ] **Remove Code**: I think lines 3219 and 3220 are unecessary. I believe the select function will just grab the column you specify. No need to specify -code_urn and _RECTYPE as these won't be selected anyways.
- [ ] **Step 7**: Instead of 4 sepearete tibbles, just combine to 1 tibble for reduction of code.  
- [ ] **Unit tests**: Create Unit test for function