# Review of `prepare_area_send.R`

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

**These comments are in relation to `prep_area_send_download()` in `qa_data_functions.r`**
- [X] In the case_when() function - line 157, replacement strings are excessively long, I wonder if they can be broken among multiple lines. There is also HTML code within these strings which could mean breaking the line for ease of read will result in bad formatting on the webpage. Check with senior Dev.
- [X] Line 167 - replacement of NAs with 0, maybe to keep consistent replace with -999 instead
- [X] line 171 to 172 - select function trails, increase the number of breaks 

