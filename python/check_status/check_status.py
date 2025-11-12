# -*- coding: utf-8 -*-
"""
Check the status of the Area Insights staging daily update and send a Teams webhook if it has failed
""" 


import pandas as pd
import os
import sys
sys.path.append(os.path.dirname(os.path.dirname(__file__)))
from helper_functions import get_ai_staging_engine, send_teams_webhook


# setting proxies so this can be run from VMs
proxies = { 
            "http"  : "http://proxy:8080", 
            "https" : "http://proxy:8080"
            }

# get the AI staging database engine
engine = get_ai_staging_engine()

# set variables
run_time = pd.Timestamp.now()
expected_run_time = run_time.normalize() + pd.Timedelta(hours=8, minutes=50)  # expected to be started by 8.50am each day
send_failure=[] # if any failure occurs this becomes 1 and then sends an error message to teams


# Try the connection to AI staging - if it doesnt work then doesnt do anything else
try:
    with engine.connect() as connection:
        print("Connection to area insights staging database using Windows Authentication successful!")

    # get the last run from the auto audit log
    auto_log = pd.read_sql("select TOP 1 * from _auto_audit_log ORDER BY StartTime DESC;", engine)
    last_run = auto_log['StartTime'].iloc[0]

    # check if the last run was successful and on time
    if last_run < expected_run_time:
        print("The last daily update did not start on time - sending failure message to Teams")
        failure_string = "The last daily update did not start on time"
        send_failure = 1
    elif auto_log['Status'].iloc[0] != 'Success':
        print("The last daily update did not complete successfully - sending failure message to Teams")
        failure_string = "The last daily update did not complete successfully"
        send_failure = 1
    else:
        print("Area Insights staging daily update completed successfully")

except Exception as e:
    print(f"Connection to area insights staging failed: {e}")
    failure_string = f"Connection to area insights staging failed: {e}"
    send_failure = 1



### send a webhook message to teams ###
if send_failure:
    send_teams_webhook(failure_string)