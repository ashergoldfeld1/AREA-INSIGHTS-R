# -*- coding: utf-8 -*-
"""
Code to web scrape from the directors of childrens services directory list. 
Fuzzy matching between la name on DCS site and ONS name to get ONS code. See notes and issues.

Inputs:
    URL for the website (line 31)
    ONS codes from area_insights_staging SQL database _local_authority_codes_lookup (line 114)

Outputs:
    Saves an Excel with the dataframe and a sheet on when the scraping happened (can change path on line 151)
    Uploads to area_insights_staging SQL database _dcs_information
    Sets NA to 'Not provided'

Notes and issues:
    Northamptonshire has to be manually removed because it doesn't exist anymore and the fuzzy matching gets confused (as at 12th June 25 - see line 98)
    There is a messy fix because York was getting confused in the fuzzy matching as East Riding of Yorkshire (see line 134)
"""

import requests 
from bs4 import BeautifulSoup
import pandas as pd
from datetime import datetime
from sqlalchemy import create_engine
from fuzzywuzzy import process
import re


# URL of the website. 
url = 'https://www.adcs.org.uk/directory/directory_list/directors-of-childrens-services/' 

# setting proxies so this can be run from VMs
proxies = { 
              "http"  : "http://proxy:8080", 
              "https" : "http://proxy:8080"
            }

# connection string for SQL connection
connection_string = (
    'mssql+pyodbc://@daisql1hq.ofsteded.ofsted.gov.uk/area_insights_staging'
    '?driver=ODBC+Driver+17+for+SQL+Server'
    '&trusted_connection=yes' 
    '&TrustServerCertificate=yes' 
)

connection_string_sc = (
    'mssql+pyodbc://@daisql1hq.ofsteded.ofsted.gov.uk/SC_LUT'
    '?driver=ODBC+Driver+17+for+SQL+Server'
    '&trusted_connection=yes' 
    '&TrustServerCertificate=yes' 
)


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
    
    # manual removal of northamptonshire - doesnt exist anymore
    i = df[(df.local_authority_name == "Northamptonshire Children’s Trust")].index
    df = df.drop(i)
    
    df.dropna(how='all', inplace=True) # delete the rows with all null

    # upload and get table  to/from SQL
    engine = create_engine(connection_string)

    # Test the connection
    # try:
    #     with engine.connect() as connection:
    #         print("Connection to area insights database using Windows Authentication successful!")
    # except Exception as e:
    #     print(f"Connection to area insights failed: {e}")
    
    # read sql table of the ons codes    
    # ons_codes = pd.read_sql_table('_local_authority_codes_lookup', con=engine)

    engine_sc = create_engine(connection_string_sc)

    try:
        with engine_sc.connect() as connection:
            print("Connection to social care database using Windows Authentication successful!")
    except Exception as e:
        print(f"Connection to social care failed: {e}")

    # read sql table of the ons codes    
    ons_codes = pd.read_sql_table('lut_LocalAuthorities', con=engine_sc)

    df_joined = df.merge(ons_codes, how='left', left_on='local_authority_name' , right_on='adcs_name')

    df_tidy = df_joined[['local_authority_name', 'gss_code', 'dcs_name']]

    # function to clean the la name, removes whitespace and commas and common suffixes from the la name on the dcs website
    # def clean_la_name(name):
    #     if pd.isna(name):
    #         return None
    #     # Remove commas
    #     name = name.replace(',', '')
    #     # Remove common suffixes
    #     name = re.sub(r'\b(Royal|Borough|London Borough|Metropolitan|County|City|Council|District)\b', '', name, flags=re.IGNORECASE)
    #     # Remove extra whitespace
    #     return re.sub(r'\s+', ' ', name).strip()
    
    # ons_codes['clean_name'] = ons_codes['la_name'].apply(clean_la_name)
    # ons_names = ons_codes['clean_name'].dropna().tolist()  # Just in case ons also has None

    # df['clean_name'] = df['local_authority_name'].apply(clean_la_name) 
    
    # # messy fix for York / ERoY confusion
    # df['clean_name'] = df['clean_name'].replace('of York', 'York')

    # # fuzzy matching function to get the closest la name with None handling
    # def get_best_match(name, choices, threshold=80):
    #     if pd.isna(name):
    #         return None
    #     match = process.extractOne(name, choices)
    #     if match and match[1] >= threshold:
    #         return match[0]
    #     return None

    # df['matched_ons_name'] = df['clean_name'].apply(lambda x: get_best_match(x, ons_names))
    
    # df_joined = df.merge(ons_codes, how='left', left_on='matched_ons_name' , right_on='clean_name')
        
    # # if there are multiple DCS for the same LA this will join their names together separated by a comma        
    # df_grouped = df_joined.groupby(['la_name','ons_code'])['dcs_name'].apply(lambda x: ', '.join(x)).reset_index()
    
    # df_tidy = df_grouped[['la_name', 'ons_code', 'dcs_name']]
    
    output_path = r'output/dcs_web_scrape.xlsx'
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

    #update information publication and update date time info
    data_sources.loc[data_sources['publication_identifier'] == 'dcs_info', 'publication_date'] = pd.Timestamp.now() 
    data_sources.loc[data_sources['publication_identifier'] == 'dcs_info', 'update_date'] = pd.Timestamp.now() 

    #send data back to sql
    data_sources.to_sql("_data_sources", engine, if_exists="replace")

else:
    print("Failed to retrieve the webpage. Status code:", response.status_code)