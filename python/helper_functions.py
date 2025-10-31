from sqlalchemy import create_engine
import os
from dotenv import load_dotenv
import requests 
import json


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
