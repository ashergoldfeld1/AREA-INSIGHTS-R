# Review of `prepare_ehe_data.R`

**Reviewed by**: Asher, 21/11/25, Carmel, 25/11/25
**Actioned by**: Asher, 25/11/25  

## Documentation

Any new code includes all the following forms of documentation:

- [Y] **Function Documentation** as docstrings within the function definition.
- [Y] **Examples** demonstrating major functionality, which runs successfully locally.

## Functionality

- [Y] **Installation**: Installation or build of the code succeeds.
- [Y] **Functionality**: Any functional claims of new code have been confirmed.
- [ ] **Automated tests**: Unit tests cover essential functions for a reasonable range
  of inputs and conditions. All tests pass on your local machine.
- [Y] **Packaging guidelines**: New code conforms to the project contribution
  guidelines.
  
---

## Review comments

### Script Comments

- [Y] **Documentation**: Add link to data at the top of the document for ease of access
- [Y] **Documentation**: Split up top line and maybe add more information on what this document does
- [Y] **Documentation**: Could the description of the publication be more informative? (line 169)
- [Y] **Modularisation**: Steps 2 and 3 need to be rewritten as a two functions that can be put into `qa_data_functions.R` to do data wrangling. Additionally, remove unused libraries after modularisation.
- [Y] **Hard coded**: Lines 23 and 59 the year is hard coded, change this so it's the max year in the column
- [Y] **Data Import**: Line 98 we bring in the population data using a sql query. Could we make this a function and more consistent?

```R
    ai_db <- dbConnect(odbc::odbc(), "daisy", database = "area_insights_staging")

    ey_pop <-
    tbl(
        ai_db,
        I("dbo._area_populations")
    ) |>
    collect()
```

- [Y] **Filter** Could the filter be simplified to be col names Reception + starting with Year?
- [N] **Consistency**: variable names should be lower case e.g. ehe_Total should be ehe_total. I'd fix this but it'll have a knock on effect on the SQL queries - Not done to not mess up SQL queries AG
- [Y] **QA Check**: After function has been created, add if statements checking correct length and no NA's - they should throw errors if detected
- [Y] **Unit Tests**: After function has been created, create unit tests for it
- [Y] **Trailing line** Line 172 (last one), too long - break up