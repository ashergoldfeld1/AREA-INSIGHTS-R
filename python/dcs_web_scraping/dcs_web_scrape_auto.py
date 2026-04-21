# -*- coding: utf-8 -*-
"""
Code to web scrape from the directors of childrens services directory list. 
Joins between la name on DCS site and ADCS name to get ONS code. 
This version is tailored for the automated upload.

Inputs:
    URL for the website (line 32)
    ONS codes from SC_LUT SQL database lut_localauthorities (line 44 connection string - shouldnt need updating)

Outputs:
    Saves an Excel with the dataframe and a sheet on when the scraping happened (can change path on line 166)
    Uploads to area_insights_staging SQL database _dcs_information
    Sets NA to 'Not provided' - this is currently what happens with trusts, need to see what SC do with these and copy
    Updates the data sources table on AI staging with the current time for the update date
    If the code fails at any point it sends a message to the automation updates AI team channel

Notes:
    Initially this was written using fuzzy matching to join to get the ons code. 
    It's been updated to use the lut_LocalAuthorities table from social care because it has the ADCS name in. 
    Sometimes the names change on the website and this should be manually changed in the LUT
    See the non auto py code to get this code (commented out)
"""

import requests 
from bs4 import BeautifulSoup
import pandas as pd
from datetime import datetime
from sqlalchemy import create_engine
import os
import sys
sys.path.append(os.path.dirname(os.path.dirname(__file__)))
from helper_functions import get_ai_staging_engine, send_teams_webhook, check_missing_area_codes


# URL of the website. 
url = 'https://www.adcs.org.uk/directory/directory_list/directors-of-childrens-services/' 


# connection string for the social care lu database 
# where we get the adcs name from to join with ons/gss code
connection_string_sc = (
    'mssql+pyodbc://@daisql1hq.ofsteded.ofsted.gov.uk/SC_LUT'
    '?driver=ODBC+Driver+17+for+SQL+Server'
    '&trusted_connection=yes' 
    '&TrustServerCertificate=yes' 
)

# setting proxies so this can be run from VMs
proxies = { 
            "http"  : "http://proxy:8080", 
            "https" : "http://proxy:8080"
            }

# get the AI staging database engine
engine = get_ai_staging_engine()

# set up data_log df
schema={"identifier": "str", "date": "datetime64[ns]", "message": "str", "class": "str"}
data_log = pd.DataFrame(columns=schema.keys()).astype(schema)

run_time = pd.Timestamp.now()
send_failure=[] # if any failure occurs this becomes 1 and then sends an error message to teams

# Try the connection to AI staging - if it doesnt work then doesnt do anything else
try:
    with engine.connect() as connection:
        print("Connection to area insights database using Windows Authentication successful!")

    ### Web scraping starts here ###
    # Send a request to the website with proxies
    response = requests.get(url, proxies=proxies)

    # Check if the request was successful
    if response.status_code == 200:
        # Parse the HTML content
        soup = BeautifulSoup(response.content, "html.parser")
        
        # find all the listings with the wpbdp-listing tag
        directory_listings = soup.find_all("div", class_="wpbdp-listing")
        
        data_list = []

        for listing in directory_listings:
            local_authority_element = listing.find("div", class_="wpbdp-field-local_authority")
            local_authority = local_authority_element.find("div", class_="value").get_text(strip=True) if local_authority_element else None
            
            name_element = listing.find("div", class_="wpbdp-field-name")
            name = name_element.find("div", class_="value").get_text(strip=True) if name_element else None
            
            job_title_element = listing.find("div", class_="wpbdp-field-job_title")
            job_title = job_title_element.find("div", class_="value").get_text(strip=True) if job_title_element else None
            
            email_element = listing.find("div", class_="wpbdp-field-email")
            email = email_element.find("div", class_="value").get_text(strip=True) if email_element else None
            
            region_element = listing.find("div", class_="wpbdp-field-region")
            region = region_element.find("div", class_="value").get_text(strip=True) if region_element else None

            # Store the information in a dictionary
            data_list.append({
                "local_authority_name": local_authority,
                "dcs_name": name,
                "job_title": job_title,
                "email": email,
                "region": region
            })

        # Convert to df and save as csv
        df = pd.DataFrame(data_list)
        
        df.dropna(how='all', inplace=True) # delete the rows with all null

        # if anything was scraped / if not dont do anything more
        if len(df) > 1:
            df_row = pd.DataFrame([{
                "identifier": "scrape_output", 
                "date": run_time,
                "message": f"Scrape was successful with {len(df)} rows",
                "class": "Success"
            }])

            data_log = pd.concat([data_log, df_row], ignore_index=True)

            # Test the connection to social care lut tables
            engine_sc = create_engine(connection_string_sc)

            # try the connection to the SC LUT if that doesnt work then dont do anything else
            try:
                with engine_sc.connect() as connection:
                    print("Connection to social care database using Windows Authentication successful!")
                    
                # read sql table of the ons codes    
                ons_codes = pd.read_sql_table('lut_LocalAuthorities', con=engine_sc)

                df_joined = df.merge(ons_codes, how='left', left_on='local_authority_name' , right_on='adcs_name')

                df_tidy = df_joined[['local_authority_name', 'gss_code', 'dcs_name', 'job_title', 'email']]

                # Check all area codes are present
                if check_missing_area_codes(df_tidy['gss_code'].tolist()):
                    output_path = r'dcs_web_scrape.xlsx'
                    df_tidy.to_excel(output_path, sheet_name='Info', index=False, na_rep='Not provided')
                    
                    # Prepare a notes sheet with the current date
                    notes_sheet = {'Date updated': [datetime.now()]}
                    notes_df = pd.DataFrame(data=notes_sheet)
                    
                    # Append the notes to the same Excel file in a separate sheet
                    with pd.ExcelWriter(output_path, engine='openpyxl', mode='a') as writer:
                        notes_df.to_excel(writer, sheet_name='Notes', index=False)
                    
                    # send to sql
                    df_tidy.to_sql('_dcs_information', con=engine, if_exists='replace', index=False)

                    # Update data sources page
                    data_sources = pd.read_sql("select * from _data_sources;", engine)

                    if (data_sources['publication_identifier'] == 'dcs').any():
                        #update information publication and update date time info
                        data_sources.loc[data_sources['publication_identifier'] == 'dcs', 'publication_date'] = run_time
                        data_sources.loc[data_sources['publication_identifier'] == 'dcs', 'update_date'] = run_time 
                    else:
                        new_row = {
                            'publication_identifier': 'dcs',
                            'publication_name': 'ADCS: Directory list',
                            'publisher': 'The Association of Directors of Children''s Services',
                            'publication_url': 'https://www.adcs.org.uk/directory/directory_list/directors-of-childrens-services/',
                            'publication_date': run_time,
                            'update_date': run_time,
                            'description_of_publication': 'Name, job title, and email addresses for the director of children''s services for each local authority and trust. <br>This data has been web scraped.',
                            'geographies': 'Local authority and trusts' 
                        }
                        new_row_df = pd.DataFrame([new_row])
                        # Concatenate the dfs
                        data_sources = pd.concat([data_sources, new_row_df], ignore_index=True)

                    #send data back to sql
                    data_sources.to_sql("_data_sources", engine, if_exists="replace", index=False)

                else:
                    print(f"Missing area codes")
                    missing_row = pd.DataFrame([{
                        "identifier": "area_codes",
                        "date": run_time,
                        "message": "Missing area codes",
                        "class": "Failure"
                    }])

                    data_log = pd.concat([data_log, missing_row], ignore_index=True)
                    send_failure = 1

            except Exception as e:
                print(f"Connection to social care failed: {e}")
                sc_row = pd.DataFrame([{
                    "identifier": "social_care_connection",
                    "date": run_time,
                    "message": f"Connection to social care failed: {e}",
                    "class": "Failure"
                }])

                data_log = pd.concat([data_log, sc_row], ignore_index=True)
                send_failure = 1

            data_log.to_sql('_dcs_audit_log', con=engine, if_exists='append', index=False)

        else:     
            df_row = pd.DataFrame([{
                "identifier": "scrape_output", 
                "date": run_time,
                "message": f"Scrape was not successful with {len(df)} rows",
                "class": "Failure"
            }])   
            
            data_log = pd.concat([data_log, df_row], ignore_index=True)
            data_log.to_sql('_dcs_audit_log', con=engine, if_exists='append', index=False)
            send_failure = 1

    else:
        print("Failed to retrieve the webpage. Status code:", response.status_code)
        scraping_row = {
            "identifier": "scraping_connection",
            "date": run_time,
            "message": f"Failed to retrieve the webpage. Status code: {response.status_code}",
            "class": "Failure"
        }
        data_log = pd.concat([data_log, scraping_row], ignore_index=True)
        
        data_log.to_sql('_dcs_audit_log', con=engine, if_exists='append', index=False)

        send_failure = 1

except Exception as e:
    print(f"Connection to area insights failed: {e}")
    ai_row = pd.DataFrame([{
        "identifier": f"Connection to area insights failed: {e}"
    }])
    send_failure = 1


### send a webhook message to teams ###
if send_failure:
    send_teams_webhook(f"DCS upload failed ({run_time})")