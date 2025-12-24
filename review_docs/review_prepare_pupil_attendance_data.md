# Review of `prepare_pupil_attendance_data_auto.R`

**Reviewed by**: Edward Giles, 25/11/2025 and Carmel 24/12/25
**Actioned by**: INSERT NAME, INSERT DATE 

I am reviewing both of the prepare_pupil_attendance_data files in here.
Because tbh the non-auto version should be removed. The auto version is working fine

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

## Review comments for `prepare_pupil_attendance_data`

- [ ] **Delete this file**: delete this file. No longer needed


## Review comments for `prepare_pupil_attendance_data_auto`

### Script comments
- [ ] **constants.R** Proxy info on lines 15-17 could be put into the constants.R file (this file will then need calling)
- [ ] **constants.R** the call to set up the connection to the db is in constants.R so line 31&32 can be removed. Change instnces of `ai_staging_db` to `daisy_area_insights_staging`
- [ ] **Long text lines**: Split across mulitples lines on lines: 64, 95


### Function comments 

- [ ] These four functions should be moved to `helpers/helper_functions` or a new helper file for the web scraping e.g. `helpers/web_scraping_functions`

#### web_scrap_new_page
- [ ] **Unit test**: required

#### web_scrap_download_url
- [ ] **Unit test**: required

#### web_scrape_check_successful_download
- [ ] **Unit test**: required

#### web_scrape_publication_date
- [ ] **Unit test**: required

