from sqlalchemy import create_engine
import os
from dotenv import load_dotenv
import requests 
import json
import pandas as pd


# setting proxies so this can be run from VMs
proxies = { 
            "http"  : "http://proxy:8080", 
            "https" : "http://proxy:8080"
            }

def get_ai_staging_engine():
    """
    Docstring for get_ai_staging_engine
    """

    # connection string for SQL connection to AI staging
    connection_string = (
        'mssql+pyodbc://@daisql1hq.ofsteded.ofsted.gov.uk/area_insights_staging'
        '?driver=ODBC+Driver+17+for+SQL+Server'
        '&trusted_connection=yes' 
        '&TrustServerCertificate=yes' 
    )

    # Test the connection to AI staging
    engine = create_engine(connection_string)
    return engine


def send_teams_webhook(message):
    """
    Docstring for send_teams_webhook
    """
    
    load_dotenv()

    teams_webhook_url = os.getenv('teams_webhook_url')

    attachment = {
        "attachments": [{
        "contentType": "application/vnd.microsoft.card.adaptive",
        "content": {
            "$schema": "http://adaptivecards.io/schemas/adaptive-card.json",
            "type": "AdaptiveCard",
            "version": "1.0",
            "body": [
                {
                    "type": "TextBlock",
                    "text": message
                }]
        }}]}

    # Send the POST request
    response = requests.post(
        url=teams_webhook_url,
        headers={"Content-Type": "application/json"},
        data=json.dumps(attachment),
        proxies=proxies
        )
    
    return response.status_code


def check_missing_area_codes(actual_codes):
    ''' This function checks for missing area codes by comparing the actual area codes with the 
    expected area codes from the AI staging database. 
    It returns True if all area codes are present, and False if there are any missing area codes.

    params:
    actual_codes: A list of area codes that were actually found in the data.
    return: A boolean value indicating whether all area codes are present (True) 
    or if there are missing area codes (False).
    '''

    # get the AI staging database engine
    engine = get_ai_staging_engine()

    with engine.connect() as connection:
        print("Connection to area insights database using Windows Authentication successful!")

    la_region_nat_codes = pd.read_sql_table('_la_region_national_ons_codes', con=engine)
    la_codes = la_region_nat_codes[la_region_nat_codes['type'] == 'LA']

    expected_codes = la_codes['ons_code'].tolist()

    missing_codes = set(expected_codes) - set(actual_codes)

    if missing_codes:
        print(f"Missing area codes: {missing_codes}")
        check_pass = False
    else:
        print("All area codes are present.")
        check_pass = True

    return check_pass