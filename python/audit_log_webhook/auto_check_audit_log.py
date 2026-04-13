"""
Code to automatically check the audit log each day to notify team of any warnings or errors 
when running the daily update. Also checks to see if the auto update was ran.

Inputs:
    audit_log from the area_inisghts_staging database


Outputs:
    If a warning or error is present, it sends a message to the automation updates AI team channel

Notes:

"""
import requests
import pandas as pd
from datetime import datetime
from sqlalchemy import create_engine
import os
import sys
sys.path.append(os.path.dirname(os.path.dirname(__file__)))
from helper_functions import get_ai_staging_engine, send_teams_webhook

# get the AI staging database engine
engine = get_ai_staging_engine()

# setting proxies so this can be run from VMs
proxies = { 
            "http"  : "http://proxy:8080", 
            "https" : "http://proxy:8080"
            }
# Try the connection to AI staging - if it doesnt work then sends a webhook
try:
    with engine.connect() as connection:
        print("Connection to area insights database using Windows Authentication successful!")
    
    # read sql table of the auto audit log  
    audit_log = pd.read_sql_table('_auto_audit_log', con=engine).sort_values('StartTime', ascending=False)    
    
    # Get date of last log
    last_log_date = audit_log.iloc[0,1]
    today = datetime.now()
    
    if today.date() != last_log_date.date():
        send_teams_webhook(f"Auto update was not ran today, investigate.") 
        
    if audit_log.iloc[0,3] == 'Success':
        send_teams_webhook(f"Warning or error present in daily update, investigate.")   
    
except:
    send_teams_webhook(f"Connection to database failed on check of auto audit log.")  