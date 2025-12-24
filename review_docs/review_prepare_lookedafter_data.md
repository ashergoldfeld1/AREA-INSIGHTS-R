# Review of `prepare_lookedafter_data.R`

**Reviewed by**: Carmel Howe 24/12/25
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

- [ ] There's new data. When actioning the comments can you update to the new dataset pls:
https://explore-education-statistics.service.gov.uk/find-statistics/children-looked-after-in-england-including-adoptions/2025
I've made a planner card


### `prepare_looked_after_data.R`

- [ ] **Documentation**: Text at top of document is incorrect. Correct and include data link.
- [ ] **Comments**: line 34 is incorrect
- [ ] **Comments**: numbering is all off (e.g. going from 3. to 6. (line 37)). Either make consistent or remove
- [ ] **constants.R**: the call to set up the connection to the db is in constants.R so line 38&59 can be removed. Change instances of `ai_staging_db` to `daisy_area_insights_staging`
- [ ] **Packages**: clean up this import - we probably don't need them all because most are in qa_data_functions
- [ ] **Pipe operator**: line 53 used dplyr pipe change to base R for consistency
- [ ] **Trailing line**: Line 75 (last one), too long - break up


### `prep_lookedafter_area_download`

- [ ] **Documentation**: check the docstring, not sure if the args are accurate
- [ ] Line 1850 we use slicemax in other places for getting the most recent year, consider changing
- [ ] Line 1851 Should we pass the population count title as a variable so that this file needs changing less often? 
- [ ] **Modularisation**: Line 1856 use the Yorkshire/NE function
- [ ] **Modularisation**: line 1860-1864 could be turned into a function (used in other prep functions as well)
- [ ] **QA Checks**: Include if statements to check that correct number of LA's, etc. 
- [ ] **Unit Tests**: needed


### `prep_lookedafter_agegroup_download`

- [ ] **Documentation**: check the docstring, update the args
- [ ] **Modularisation**: use the get_population_data function from helpers/helper_functions.R instead of lines 1890-1902
- [ ] Line 1850 we use slicemax in other places for getting the most recent year, consider changing
- [ ] **Modularisation**: Line 1856 use the Yorkshire/NE function
- [ ] **QA Checks**: Include if statements to check that correct number of LA's, etc. 
- [ ] **Unit Tests**: needed


### `qa_database_report.Rmd`

- [ ] For both area and age group include the area check