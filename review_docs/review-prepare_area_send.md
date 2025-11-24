# Review of `prepare_area_send.R`

**Reviewed by**: Asher, 21/11/25
**Actioned by**: Carmel, 24/11/25

## Documentation

Any new code includes all the following forms of documentation:

- [Y] **Function Documentation** as docstrings within the function definition.
- [Y] **Examples** demonstrating major functionality, which runs successfully locally.

## Functionality

- [Y] **Installation**: Installation or build of the code succeeds.
- [Y] **Functionality**: Any functional claims of new code have been confirmed.
- [Y] **Automated tests**: Unit tests cover essential functions for a reasonable range
  of inputs and conditions. All tests pass on your local machine.
- [Y] **Packaging guidelines**: New code conforms to the project contribution
  guidelines.
  
---

## Review comments

**These comments are in relation to `prep_area_send_download()` in `qa_data_functions.r`**
- [Y] In the case_when() function - line 157, replacement strings are excessively long, I wonder if they can be broken among multiple lines. There is also HTML code within these strings which could mean breaking the line for ease of read will result in bad formatting on the webpage. Check with senior Dev.
    CH - they can be broken over lines and they render correctly on the app (they look funky in csv and on SQL)
- [Y] Line 167 - replacement of NAs with 0, maybe to keep consistent replace with -999 instead
- [Y] line 171 to 172 - select function trails, increase the number of breaks 

