# Review of `prepare_health_index_scores.R`

**Reviewed by**: Edward Giles, 21/11/2025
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

###  Script comments

- [ ] **Data link**: Add link to data source at top for ease of access
- [ ] **Loading packages**: For loading data packages chnages from use(...) to library (...)
- [ ] **Packages**: is dplyr needed?
- [ ] **Section numbering**: Goes from section 2 to section 6, rewrite in correct order
- [ ] **Excel csv (line 32)**: Could this be just write_csv
- [ ] **Line long in final section (line 50)**: Split accross multiple lines

###  Function comments

- [ ] **Text lines too long in documentation**: Break text onto multiple lines
- [ ] **Consistent use of row binding**: Use one of bind_rows and rbind 
- [ ] **Include QA check for correct number of rows in data frame**: Add after step 5 
- [ ] **Section numbering**:Starts at #3, rewrite in correct order