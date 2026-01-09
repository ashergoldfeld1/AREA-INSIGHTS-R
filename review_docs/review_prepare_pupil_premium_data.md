# Review of `prepare_pupil_premium_data.R`

**Reviewed by**: Carmel Howe, 24/12/25
**Actioned by**: Asher Goldfeld, 02/01/2026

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

### `prepare_pupil_premium_data.R`

- [Y] **Documentation**: Add more intro to the top of the file
- [Y] **constants.R**: scipen options are in constants.R so can be removed. Include import of constants.R
- [Y] **constants.R**: the call to set up the connection to the db is in constants.R so line 27 can be removed. Change instances of `ai_db` to `daisy_area_insights_staging`
- [Y] **Trailing line**: Line 75 (last one), too long - break up


### `qa_data_functions.R`

- [Y] prep_pp_area_download is in the contents twice


### `prep_pp_area_download`

- [Y] **Documentation**: Check docstring
- [Y] line 1406 feels like an unnecessary rename. Could just make part of the select statement. 
- [Y] **constants.R**: the call to set up the connection to the db is in constants.R so line 1439 can be removed. Change instances of `ai_db` to `daisy_area_insights_staging`
- [Y] **Modularisation**: could make the la codes lookup a function
- [Y] **NA change** : could do a mutate across rather than each of these individual lines e.g.

```R
    mutate(
        across(
            c(ends_with("pupils"), ends_with("attainment8")),
            \(x) {
                case_when(
                    is.na(x) ~ -999,
                    TRUE ~ x
                )
            }
        )
    )
```

- [Y] **Trailing line**: Line 1491 (last one), too long - break up
- [Y] **Unit tests**: needed


### `qa_database_report.Rmd`

- [Y] Include the area check